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
  GroqService({required String apiKey, String? model, http.Client? client})
    : apiKey = VisionService.normalizeKey(apiKey),
      model = model ?? defaultModel,
      _client = client ?? http.Client();

  final String apiKey;
  final String model;
  final http.Client _client;

  static const String defaultModel = 'llama-3.3-70b-versatile';
  static const String endpoint =
      'https://api.groq.com/openai/v1/chat/completions';

  /// Text lookups are tiny; a dead one should fail fast enough to fall back.
  static const Duration timeout = Duration(seconds: 12);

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
      throw ScanException(
        response.statusCode >= 500
            ? ScanErrorKind.server
            : ScanErrorKind.badRequest,
        statusCode: response.statusCode,
        model: model,
        rawBody: response.body,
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
