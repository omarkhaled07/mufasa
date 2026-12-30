import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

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
    this.cause,
  });

  final ScanErrorKind kind;
  final int? statusCode;
  final String? rawBody;
  final String? model;
  final String? cause;

  /// Short, screenshot-friendly technical summary.
  String get details {
    final parts = <String>[];
    if (statusCode != null) parts.add('HTTP $statusCode');
    if (model != null) parts.add('model: $model');
    if (cause != null && cause!.trim().isNotEmpty) parts.add(cause!.trim());
    if (rawBody != null && rawBody!.trim().isNotEmpty) {
      final body = rawBody!.trim();
      parts.add('response: ${body.length > 600 ? body.substring(0, 600) : body}');
    }
    return parts.join('\n');
  }

  @override
  String toString() => 'ScanException(${kind.name}) $details';
}

/// Estimates a meal's macros from a photo with a Gemini vision model.
///
/// The model list is tried in order: if Google retires or renames a model the
/// next one is used automatically, and the error the user sees names the last
/// model that was tried.
class VisionService {
  VisionService({required String apiKey, List<String>? models})
      : apiKey = normalizeKey(apiKey),
        models = models ?? defaultModels;

  final String apiKey;
  final List<String> models;

  /// A pasted key can carry a newline, a space or an invisible character.
  /// Sent as a header, any of those makes dart:io refuse the request with an
  /// HttpException, which package:http reports as a connection failure, so the
  /// app used to say "No connection" for a key that was simply not clean.
  /// Keep only the characters a key can actually contain.
  static String normalizeKey(String raw) {
    final cleaned = raw.replaceAll(
      RegExp(r'[\s\u200b-\u200f\ufeff]'),
      '',
    );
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

  Future<MealEstimate> estimateMeal(Uint8List imageBytes) async {
    if (apiKey.isEmpty) {
      throw ScanException(ScanErrorKind.noKey);
    }
    ScanException? last;
    for (final model in models) {
      try {
        return await _callModel(model, imageBytes);
      } on ScanException catch (e) {
        last = e;
        if (e.kind == ScanErrorKind.modelNotFound) continue;
        rethrow;
      }
    }
    throw last ?? ScanException(ScanErrorKind.unknown);
  }

  static String _unitPrompt(String foodName, FoodUnit unit) {
    final measure = unit.isMeasure;
    final amount = measure ? '100 ${unit == FoodUnit.ml ? 'ml' : 'g'}' : unit.promptEn;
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
    ScanException? last;
    for (final model in models) {
      try {
        final text = await _generate(model, [
          {'text': _unitPrompt(foodName, unit)}
        ]);
        try {
          final parsed = jsonDecode(_stripFences(text)) as Map<String, dynamic>;
          final e = MealEstimate.fromJson(parsed);
          if (e.calories <= 0 && e.protein <= 0 && e.carbs <= 0 && e.fat <= 0) {
            throw const FormatException('no usable values');
          }
          return e;
        } catch (_) {
          throw ScanException(ScanErrorKind.emptyResponse,
              model: model, cause: 'unparseable answer', rawBody: text);
        }
      } on ScanException catch (e) {
        last = e;
        if (e.kind == ScanErrorKind.modelNotFound) continue;
        rethrow;
      }
    }
    throw last ?? ScanException(ScanErrorKind.unknown);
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
    ScanException? last;
    for (final model in models) {
      try {
        final text = await _generate(model, [
          {'text': '$prompt\n\n$summary'}
        ]);
        final clean = text.trim();
        if (clean.isEmpty) {
          throw ScanException(ScanErrorKind.emptyResponse, model: model);
        }
        return clean;
      } on ScanException catch (e) {
        last = e;
        if (e.kind == ScanErrorKind.modelNotFound) continue;
        rethrow;
      }
    }
    throw last ?? ScanException(ScanErrorKind.unknown);
  }

  Future<MealEstimate> _callModel(String model, Uint8List imageBytes) async {
    final text = await _generate(model, [
      {'text': _prompt},
      {
        'inline_data': {
          'mime_type': 'image/jpeg',
          'data': base64Encode(imageBytes),
        }
      }
    ]);
    try {
      final parsed = jsonDecode(_stripFences(text)) as Map<String, dynamic>;
      final estimate = MealEstimate.fromJson(parsed);
      if (estimate.calories <= 0 && estimate.name.isEmpty) {
        throw const FormatException('no usable values');
      }
      return estimate;
    } catch (e) {
      throw ScanException(ScanErrorKind.emptyResponse,
          model: model, cause: 'unparseable answer', rawBody: text);
    }
  }

  /// One generateContent call; returns the model's text answer.
  Future<String> _generate(String model, List<Map<String, Object?>> parts) async {
    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent',
    );
    final body = jsonEncode({
      'contents': [
        {'parts': parts}
      ],
      'generationConfig': {'response_mime_type': 'application/json'},
    });

    final http.Response response;
    try {
      response = await http
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'x-goog-api-key': apiKey,
            },
            body: body,
          )
          .timeout(timeout);
    } on TimeoutException {
      throw ScanException(ScanErrorKind.timeout, model: model);
    } on SocketException catch (e) {
      throw ScanException(ScanErrorKind.network, model: model, cause: e.message);
    } on http.ClientException catch (e) {
      throw ScanException(ScanErrorKind.network, model: model, cause: e.message);
    } catch (e) {
      throw ScanException(ScanErrorKind.unknown, model: model, cause: '$e');
    }

    if (response.statusCode != 200) {
      throw _httpError(response.statusCode, response.body, model);
    }

    Map<String, dynamic> decoded;
    try {
      decoded = jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      throw ScanException(ScanErrorKind.emptyResponse,
          statusCode: response.statusCode, model: model, rawBody: response.body);
    }

    final feedback = decoded['promptFeedback'] as Map<String, dynamic>?;
    if (feedback != null && feedback['blockReason'] != null) {
      throw ScanException(ScanErrorKind.blocked,
          statusCode: response.statusCode,
          model: model,
          rawBody: 'blockReason: ${feedback['blockReason']}');
    }

    final candidates = decoded['candidates'] as List<dynamic>?;
    if (candidates == null || candidates.isEmpty) {
      throw ScanException(ScanErrorKind.emptyResponse,
          statusCode: response.statusCode, model: model, rawBody: response.body);
    }

    final first = candidates.first as Map<String, dynamic>;
    final respParts = (first['content'] as Map<String, dynamic>?)?['parts']
        as List<dynamic>?;
    final text = respParts == null || respParts.isEmpty
        ? null
        : (respParts.first as Map<String, dynamic>)['text'] as String?;
    if (text == null || text.trim().isEmpty) {
      throw ScanException(ScanErrorKind.emptyResponse,
          statusCode: response.statusCode, model: model, rawBody: response.body);
    }

    return text;
  }

  ScanException _httpError(int status, String body, String model) {
    final kind = switch (status) {
      400 => body.contains('API_KEY_INVALID')
          ? ScanErrorKind.invalidKey
          : ScanErrorKind.badRequest,
      401 || 403 => ScanErrorKind.invalidKey,
      404 => ScanErrorKind.modelNotFound,
      429 => ScanErrorKind.quota,
      >= 500 => ScanErrorKind.server,
      _ => ScanErrorKind.badRequest,
    };
    return ScanException(kind,
        statusCode: status, model: model, rawBody: body);
  }

  /// Models sometimes wrap JSON in code fences even when asked not to.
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
