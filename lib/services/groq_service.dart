import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../data/food_units.dart';
import '../data/models.dart';
import 'vision_service.dart';

/// A second, free provider for the same text lookup, so a Gemini-side abort or
/// a slow model does not leave the button useless.
///
/// Groq serves an OpenAI-compatible chat completion on its free tier and needs
/// its own key, which the user pastes in Settings like the Gemini one. No key
/// is built into the app.
class GroqService {
  GroqService({
    required String apiKey,
    String? model,
    List<String>? models,
    http.Client? client,
  }) : apiKey = VisionService.normalizeKey(apiKey),
       models = models ?? (model == null ? defaultModels : <String>[model]),
       _client = client ?? VisionService.ipv4Client();

  final String apiKey;

  /// Tried in order. Groq retires and re-tiers model ids often (the old
  /// llama-3.3-70b-versatile moved to Enterprise), so the first id that
  /// answers wins instead of the whole lookup dying on a dead name.
  final List<String> models;

  String get model => models.first;
  final http.Client _client;

  static const List<String> defaultModels = [
    'openai/gpt-oss-20b',
    'openai/gpt-oss-120b',
    'qwen/qwen3.8-27b',
    'llama-3.1-8b-instant',
  ];
  static const String endpoint =
      'https://api.groq.com/openai/v1/chat/completions';

  /// Text lookups are tiny; a dead one should fail fast enough to fall back.
  static const Duration timeout = Duration(seconds: 8);

  /// The whole Groq attempt, across every model id, so four dead ids cannot
  /// cost the user 32 seconds before Gemini is even tried.
  static const Duration totalBudget = Duration(seconds: 12);

  static String promptFor(String foodName, FoodUnit unit) {
    final measure = unit.isMeasure;
    final amount = measure
        ? '100 ${unit == FoodUnit.ml ? 'ml' : 'g'}'
        : unit.promptEn;
    final gramsHint = switch (unit) {
      FoodUnit.gram => '"grams_per_unit": 1',
      FoodUnit.ml => '"grams_per_unit": <grams that 1 ml of this food weighs>',
      _ => '"grams_per_unit": <weight in grams of that one unit>',
    };
    return '''
You are a nutrition database. The user types a food or dish name in Arabic (Egyptian dialect) or English.
Give typical nutrition for $amount of the food as normally eaten (cooked or prepared, not raw, unless it is eaten raw).
Use Egyptian recipes and preparation when the dish is Egyptian.
Reply with JSON only, in this exact shape:
{"name": "<short food name>", "calories": <kcal for $amount>, "protein": <g>, "carbs": <g>, "fat": <g>, $gramsHint}
Food name: ${jsonEncode(foodName)}
''';
  }

  Future<MealEstimate> estimateFood(String foodName, FoodUnit unit) async {
    if (apiKey.isEmpty) throw ScanException(ScanErrorKind.noKey);
    ScanException? last;
    final deadline = DateTime.now().add(totalBudget);
    for (final m in models) {
      if (DateTime.now().isAfter(deadline)) break;
      try {
        return await _ask(m, foodName, unit);
      } on ScanException catch (e) {
        last = e;
        // Only a dead model id is worth another try: a rejected request, a
        // rate limit or a dead connection would just repeat four times.
        if (e.kind == ScanErrorKind.modelNotFound) continue;
        rethrow;
      }
    }
    throw last ?? ScanException(ScanErrorKind.unknown);
  }

  Future<MealEstimate> _ask(
    String model,
    String foodName,
    FoodUnit unit,
  ) async {
    final http.Response response;
    try {
      response = await _client
          .post(
            Uri.parse(endpoint),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $apiKey',
            },
            body: jsonEncode({
              'model': model,
              'temperature': 0.2,
              'response_format': {'type': 'json_object'},
              'messages': [
                {'role': 'user', 'content': promptFor(foodName, unit)},
              ],
            }),
          )
          .timeout(timeout);
    } on TimeoutException {
      throw ScanException(ScanErrorKind.timeout, model: model);
    } on SocketException catch (e) {
      throw ScanException(
        ScanErrorKind.network,
        model: model,
        cause: e.message,
      );
    } on http.ClientException catch (e) {
      throw ScanException(
        ScanErrorKind.network,
        model: model,
        cause: e.message,
      );
    } catch (e) {
      throw ScanException(ScanErrorKind.unknown, model: model, cause: '$e');
    }

    if (response.statusCode == 401 || response.statusCode == 403) {
      throw ScanException(
        ScanErrorKind.invalidKey,
        statusCode: response.statusCode,
        model: model,
        rawBody: response.body,
      );
    }
    if (response.statusCode == 429) {
      throw ScanException(
        ScanErrorKind.quota,
        statusCode: response.statusCode,
        model: model,
        rawBody: response.body,
      );
    }
    if (response.statusCode != 200) {
      final body = response.body;
      final gone =
          response.statusCode == 404 ||
          body.contains('model_not_found') ||
          body.contains('does not exist') ||
          body.contains('decommissioned');
      throw ScanException(
        response.statusCode >= 500
            ? ScanErrorKind.server
            : (gone ? ScanErrorKind.modelNotFound : ScanErrorKind.badRequest),
        statusCode: response.statusCode,
        model: model,
        rawBody: body,
      );
    }

    try {
      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final choices = decoded['choices'] as List<dynamic>?;
      final message =
          (choices?.first as Map<String, dynamic>?)?['message']
              as Map<String, dynamic>?;
      final text = message?['content'] as String?;
      if (text == null || text.trim().isEmpty) {
        throw ScanException(
          ScanErrorKind.emptyResponse,
          statusCode: 200,
          model: model,
          rawBody: response.body,
        );
      }
      final parsed =
          jsonDecode(VisionService.stripFences(text)) as Map<String, dynamic>;
      final e = MealEstimate.fromJson(parsed);
      if (e.calories <= 0 && e.protein <= 0 && e.carbs <= 0 && e.fat <= 0) {
        throw const FormatException('no usable values');
      }
      return e;
    } on ScanException {
      rethrow;
    } catch (_) {
      throw ScanException(
        ScanErrorKind.emptyResponse,
        statusCode: 200,
        model: model,
        rawBody: response.body,
      );
    }
  }
}
