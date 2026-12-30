import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

import '../data/food_units.dart';
import '../data/models.dart';

/// What went wrong, so the UI can explain it in the user's language.
enum ScanErrorKind {
  noKey,
  invalidKey,
  network,
  timeout,
  quota,
  modelNotFound,
  emptyResponse,
  badRequest,
  server,
  blocked,
  unknown,
}

/// A scan failure with the technical detail kept for the details panel.
class ScanException implements Exception {
  ScanException(
    this.kind, {
    this.statusCode,
    this.rawBody,
    this.model,
    this.version,
    this.cause,
    this.providerNote,
  });

  final ScanErrorKind kind;
  final int? statusCode;
  final String? rawBody;
  final String? model;

  /// 'v1beta' or 'v1', when the failure came from a request.
  final String? version;
  final String? cause;

  /// What the other provider said before this one was tried, so a fallback
  /// never hides why the first provider did not answer.
  final String? providerNote;

  /// Short, screenshot-friendly technical summary.
  String get details {
    final parts = <String>[];
    if (providerNote != null && providerNote!.trim().isNotEmpty) {
      parts.add(providerNote!.trim());
    }
    if (statusCode != null) parts.add('HTTP $statusCode');
    if (model != null) parts.add('model: $model');
    if (version != null) parts.add('endpoint: $version');
    if (cause != null && cause!.trim().isNotEmpty) parts.add(cause!.trim());
    if (rawBody != null && rawBody!.trim().isNotEmpty) {
      final body = rawBody!.trim();
      parts.add(
        'response: ${body.length > 600 ? body.substring(0, 600) : body}',
      );
    }
    return parts.join('\n');
  }

  @override
  String toString() => 'ScanException(${kind.name}) $details';
}

/// Whether Google can be reached from this connection at all.
enum NetworkVerdict { ok, offline, apiUnreachable }

/// The verdict plus what actually went wrong when it is not [NetworkVerdict.ok].
class ReachabilityResult {
  const ReachabilityResult(this.verdict, {this.cause});

  final NetworkVerdict verdict;
  final String? cause;
}

/// Estimates a meal's macros from a photo with a Gemini vision model.
///
/// The model list is tried in order: if Google retires or renames a model the
/// next one is used automatically, and the error the user sees names the last
/// model that was tried.
class VisionService {
  VisionService({
    required String apiKey,
    List<String>? models,
    http.Client? client,
    http.Client? ipv4ClientOverride,
    http.Client? plainClientOverride,
  }) : apiKey = normalizeKey(apiKey),
       models = models ?? defaultModels,
       _ownsClient = client == null,
       _ipv4 = ipv4ClientOverride,
       _plain = plainClientOverride,
       _client = client ?? plainClientOverride ?? http.Client();

  /// The client the next request goes through. Swapped for an IPv4-only one
  /// when a socket is aborted: dart:io connects to the addresses DNS returns
  /// in order and gives up once an established connection dies, while a
  /// browser falls back to the other address family. On a home network with a
  /// half-broken IPv6 that is the difference between Chrome loading the page
  /// and the app reporting a dead connection.
  http.Client _client;
  final bool _ownsClient;
  bool _usingIpv4 = false;
  http.Client? _ipv4;
  final http.Client? _plain;

  /// The IPv4-only client, made once.
  http.Client get _ipv4Client => _ipv4 ??= ipv4Client();

  /// The plain client, for a network where IPv4 is the broken side.
  http.Client get _plainClient => _plain ?? http.Client();

  bool get usingIpv4 => _usingIpv4;

  /// A client that resolves IPv4 addresses only and connects straight to one.
  ///
  /// A connection factory hands dart:io a raw socket, and dart:io does NOT
  /// wrap it in TLS for an https URL: whatever comes back is used as is. So a
  /// plain socket here sent an unencrypted request to port 443, which Google
  /// answers by hanging (a timeout) and Cloudflare answers with "400 The plain
  /// HTTP request was sent to HTTPS port". The factory therefore performs the
  /// handshake itself, with the real host name so the certificate still
  /// validates and SNI is right.
  static http.Client ipv4Client() {
    final inner = HttpClient();
    inner.connectionFactory = (uri, proxyHost, proxyPort) async {
      final addresses = await InternetAddress.lookup(
        uri.host,
        type: InternetAddressType.IPv4,
      );
      if (addresses.isEmpty) {
        throw const SocketException('no IPv4 address for this host');
      }
      if (uri.scheme == 'https') {
        final raw = await Socket.connect(addresses.first, uri.port);
        final secure = await SecureSocket.secure(raw, host: uri.host);
        return ConnectionTask.fromSocket(
          Future<Socket>.value(secure),
          () => secure.destroy(),
        );
      }
      return Socket.startConnect(addresses.first, uri.port);
    };
    return IOClient(inner);
  }

  /// Google serves generateContent on both surfaces. A model that only exists
  /// on the beta one answers 404 on v1, and the chain simply moves on.
  static const List<String> apiVersions = ['v1beta', 'v1'];

  /// One immediate retry per model and endpoint: a socket aborted by the
  /// carrier or the OS (ECONNABORTED, "Software caused connection abort")
  /// usually succeeds the second time, and used to end the whole lookup.
  static const int attemptsPerModel = 2;

  /// Whole chain, so a hanging connection cannot keep the button spinning.
  static const Duration chainDeadline = Duration(seconds: 75);

  /// A text lookup is a few hundred bytes each way; 15 s per attempt and 40 s
  /// for the whole chain keeps the button from spinning.
  static const Duration textTimeout = Duration(seconds: 15);
  static const Duration textDeadline = Duration(seconds: 25);

  final String apiKey;
  final List<String> models;

  /// A pasted key can carry a newline, a space or an invisible character.
  /// Sent as a header, any of those makes dart:io refuse the request with an
  /// HttpException, which package:http reports as a connection failure, so the
  /// app used to say "No connection" for a key that was simply not clean.
  /// Keep only the characters a key can actually contain.
  static String normalizeKey(String raw) {
    final cleaned = raw.replaceAll(RegExp(r'[\s\u200b-\u200f\ufeff]'), '');
    return cleaned;
  }

  /// True when the key the user typed had to be cleaned before it could be
  /// sent, so the app can say so instead of blaming the network.
  static bool keyHadStrayCharacters(String raw) =>
      raw.trim().isNotEmpty && normalizeKey(raw) != raw.trim();

  /// Free-tier multimodal models, newest first. Checked against Google's
  /// models, pricing and deprecations pages on 2026-12-04.
  static const List<String> defaultModels = [
    'gemini-4-hydrogen',
    'gemini-3.8-flash',
    'gemini-3.5-flash-lite',
    'gemini-3.1-flash-lite',
  ];

  /// Parses a user-supplied comma-separated list; empty falls back to the
  /// built-in chain.
  static List<String> parseModels(String raw) {
    final list = raw
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    return list.isEmpty ? defaultModels : list;
  }

  static const Duration timeout = Duration(seconds: 60);

  static const String _prompt = '''
You are a nutrition assistant. Look at the food photo and estimate what is on the plate.
Reply with JSON only, no markdown, in this exact shape:
{"name": "<dish name, short>",
 "items": ["<main ingredient with rough amount>", "..."],
 "calories": <number, kcal for the whole portion shown>,
 "protein": <number, grams>,
 "carbs": <number, grams>,
 "fat": <number, grams>}
Use typical Egyptian/Arabic portion sizes when the dish is local.
''';

  /// Runs [attempt] over every endpoint and model, retrying a dead socket once
  /// before moving on. Errors that will not change (a rejected key, quota, a
  /// blocked answer) stop the chain at once.
  Future<T> _runChain<T>(
    Future<T> Function(String version, String model) attempt, {
    Duration? deadlineAfter,
    bool preferIpv4 = false,
  }) async {
    final deadline = DateTime.now().add(deadlineAfter ?? chainDeadline);
    // A text lookup starts on the IPv4-only path: on a network with a broken
    // IPv6 the plain stack dies first, and that dead attempt was the wait the
    // user saw. The plain stack stays as the fallback the other way round.
    if (preferIpv4 && _ownsClient && !_usingIpv4) {
      _client = _ipv4Client;
      _usingIpv4 = true;
    }
    ScanException? last;
    for (final version in apiVersions) {
      for (final model in models) {
        for (var tries = 0; tries < attemptsPerModel; tries++) {
          if (DateTime.now().isAfter(deadline)) {
            throw last ??
                ScanException(
                  ScanErrorKind.timeout,
                  model: model,
                  version: version,
                );
          }
          try {
            return await attempt(version, model);
          } on ScanException catch (e) {
            last = e;
            final retryable =
                e.kind == ScanErrorKind.network ||
                e.kind == ScanErrorKind.timeout;
            if (retryable && tries + 1 < attemptsPerModel) {
              // The retry after a dead socket switches address family: IPv4
              // only when the plain stack died, the plain stack when the
              // IPv4 one did.
              if (_ownsClient) {
                if (_usingIpv4) {
                  _client = _plainClient;
                  _usingIpv4 = false;
                } else {
                  _client = _ipv4Client;
                  _usingIpv4 = true;
                }
              }
              continue;
            }
            if (retryable || e.kind == ScanErrorKind.modelNotFound) break;
            rethrow;
          }
        }
      }
    }
    throw last ?? ScanException(ScanErrorKind.unknown);
  }

  /// Is Google reachable from this connection at all, and is it the AI host
  /// that is blocked rather than the whole internet? Two tiny requests, so a
  /// failed lookup can say which one it was.
  Future<ReachabilityResult> reachability() async {
    Future<String?> probe(String url) async {
      try {
        final r = await _client
            .get(Uri.parse(url))
            .timeout(const Duration(seconds: 12));
        return r.statusCode < 500 ? null : 'HTTP ${r.statusCode} from $url';
      } catch (e) {
        return '$e';
      }
    }

    final plain = await probe('https://www.gstatic.com/generate_204');
    if (plain != null) {
      return ReachabilityResult(NetworkVerdict.offline, cause: plain);
    }
    final api = await probe(
      'https://generativelanguage.googleapis.com/v1beta/models',
    );
    if (api != null) {
      return ReachabilityResult(NetworkVerdict.apiUnreachable, cause: api);
    }
    return const ReachabilityResult(NetworkVerdict.ok);
  }

  Future<MealEstimate> estimateMeal(Uint8List imageBytes) async {
    if (apiKey.isEmpty) {
      throw ScanException(ScanErrorKind.noKey);
    }
    return _runChain(
      (version, model) => _callModel(version, model, imageBytes),
    );
  }

  static String _unitPrompt(String foodName, FoodUnit unit) {
    final measure = unit.isMeasure;
    final amount = measure
        ? '100 ${unit == FoodUnit.ml ? 'ml' : 'g'}'
        : unit.promptEn;
    final gramsHint = switch (unit) {
      FoodUnit.gram => '"grams_per_unit": 1',
      FoodUnit.ml => '"grams_per_unit": <grams that 1 ml of this food weighs, for example 1.03 for milk>',
      _ => '"grams_per_unit": <weight in grams of that one unit>',
    };
    return '''
You are a nutrition database. The user types a food or dish name in Arabic (Egyptian dialect) or English.
Give typical nutrition for $amount of the food as normally eaten (cooked or prepared, not raw, unless it is eaten raw).
Use Egyptian recipes and preparation when the dish is Egyptian.
Reply with JSON only, no markdown, in this exact shape:
{"name": "<short food name>", "calories": <kcal for $amount>, "protein": <g>, "carbs": <g>, "fat": <g>, $gramsHint}
Food name: ${jsonEncode(foodName)}
''';
  }

  /// Nutrition for a food name (Arabic or English) in one [unit]: per 100 g or
  /// 100 ml for measures, per single unit otherwise. Same model chain and error
  /// handling as the photo scan.
  Future<MealEstimate> estimateFood(String foodName, FoodUnit unit) async {
    if (apiKey.isEmpty) {
      throw ScanException(ScanErrorKind.noKey);
    }
    return _runChain(deadlineAfter: textDeadline, preferIpv4: true, (
      version,
      model,
    ) async {
      final text = await _generate(version, model, [
        {'text': _unitPrompt(foodName, unit)},
      ]);
      try {
        final parsed = jsonDecode(_stripFences(text)) as Map<String, dynamic>;
        final e = MealEstimate.fromJson(parsed);
        if (e.calories <= 0 && e.protein <= 0 && e.carbs <= 0 && e.fat <= 0) {
          throw const FormatException('no usable values');
        }
        return e;
      } catch (_) {
        throw ScanException(
          ScanErrorKind.emptyResponse,
          model: model,
          version: version,
          cause: 'unparseable answer',
          rawBody: text,
        );
      }
    });
  }

  /// One plain text answer from the same model chain. Used for the weekly
  /// coach note, so a week costs a single call.
  Future<String> weeklyCoachNote({
    required String prompt,
    required String summary,
  }) async {
    if (apiKey.isEmpty) {
      throw ScanException(ScanErrorKind.noKey);
    }
    return _runChain((version, model) async {
      final text = await _generate(version, model, [
        {'text': '$prompt\n\n$summary'},
      ]);
      final clean = text.trim();
      if (clean.isEmpty) {
        throw ScanException(
          ScanErrorKind.emptyResponse,
          model: model,
          version: version,
        );
      }
      return clean;
    });
  }

  Future<MealEstimate> _callModel(
    String version,
    String model,
    Uint8List imageBytes,
  ) async {
    final text = await _generate(version, model, [
      {'text': _prompt},
      {
        'inline_data': {
          'mime_type': 'image/jpeg',
          'data': base64Encode(imageBytes),
        },
      },
    ]);
    try {
      final parsed = jsonDecode(_stripFences(text)) as Map<String, dynamic>;
      final estimate = MealEstimate.fromJson(parsed);
      if (estimate.calories <= 0 && estimate.name.isEmpty) {
        throw const FormatException('no usable values');
      }
      return estimate;
    } catch (e) {
      throw ScanException(
        ScanErrorKind.emptyResponse,
        model: model,
        version: version,
        cause: 'unparseable answer',
        rawBody: text,
      );
    }
  }

  /// One generateContent call; returns the model's text answer.
  Future<String> _generate(
    String version,
    String model,
    List<Map<String, Object?>> parts, {
    Duration? timeoutOverride,
  }) async {
    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/$version/models/$model:generateContent',
    );
    final body = jsonEncode({
      'contents': [
        {'parts': parts},
      ],
      'generationConfig': {'response_mime_type': 'application/json'},
    });

    final http.Response response;
    try {
      response = await _client
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'x-goog-api-key': apiKey,
            },
            body: body,
          )
          .timeout(timeoutOverride ?? timeout);
    } on TimeoutException {
      throw ScanException(
        ScanErrorKind.timeout,
        model: model,
        version: version,
      );
    } on SocketException catch (e) {
      throw ScanException(
        ScanErrorKind.network,
        model: model,
        version: version,
        cause: e.message,
      );
    } on http.ClientException catch (e) {
      throw ScanException(
        ScanErrorKind.network,
        model: model,
        version: version,
        cause: e.message,
      );
    } catch (e) {
      throw ScanException(
        ScanErrorKind.unknown,
        model: model,
        version: version,
        cause: '$e',
      );
    }

    if (response.statusCode != 200) {
      throw _httpError(response.statusCode, response.body, model, version);
    }

    Map<String, dynamic> decoded;
    try {
      decoded = jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      throw ScanException(
        ScanErrorKind.emptyResponse,
        statusCode: response.statusCode,
        model: model,
        version: version,
        rawBody: response.body,
      );
    }

    final feedback = decoded['promptFeedback'] as Map<String, dynamic>?;
    if (feedback != null && feedback['blockReason'] != null) {
      throw ScanException(
        ScanErrorKind.blocked,
        statusCode: response.statusCode,
        model: model,
        version: version,
        rawBody: 'blockReason: ${feedback['blockReason']}',
      );
    }

    final candidates = decoded['candidates'] as List<dynamic>?;
    if (candidates == null || candidates.isEmpty) {
      throw ScanException(
        ScanErrorKind.emptyResponse,
        statusCode: response.statusCode,
        model: model,
        version: version,
        rawBody: response.body,
      );
    }

    final first = candidates.first as Map<String, dynamic>;
    final respParts =
        (first['content'] as Map<String, dynamic>?)?['parts'] as List<dynamic>?;
    final text = respParts == null || respParts.isEmpty
        ? null
        : (respParts.first as Map<String, dynamic>)['text'] as String?;
    if (text == null || text.trim().isEmpty) {
      throw ScanException(
        ScanErrorKind.emptyResponse,
        statusCode: response.statusCode,
        model: model,
        version: version,
        rawBody: response.body,
      );
    }

    return text;
  }

  ScanException _httpError(
    int status,
    String body,
    String model,
    String version,
  ) {
    final kind = switch (status) {
      400 =>
        body.contains('API_KEY_INVALID')
            ? ScanErrorKind.invalidKey
            : ScanErrorKind.badRequest,
      401 || 403 => ScanErrorKind.invalidKey,
      404 => ScanErrorKind.modelNotFound,
      429 => ScanErrorKind.quota,
      >= 500 => ScanErrorKind.server,
      _ => ScanErrorKind.badRequest,
    };
    return ScanException(
      kind,
      statusCode: status,
      model: model,
      version: version,
      rawBody: body,
    );
  }

  /// Models sometimes wrap JSON in code fences even when asked not to.
  static String stripFences(String raw) => _stripFences(raw);

  static String _stripFences(String raw) {
    var t = raw.trim();
    if (t.startsWith('```')) {
      t = t.replaceFirst(RegExp(r'^```[a-zA-Z]*\s*'), '');
      if (t.endsWith('```')) {
        t = t.substring(0, t.length - 3);
      }
    }
    final start = t.indexOf('{');
    final end = t.lastIndexOf('}');
    if (start >= 0 && end > start) {
      t = t.substring(start, end + 1);
    }
    return t.trim();
  }
}
