import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahha/data/food_units.dart';
import 'package:sahha/services/groq_service.dart';
import 'package:sahha/services/vision_service.dart';

void main() {
  test('A: explicit single model', () async {
    final key = Platform.environment['GROQ_KEY'] ?? '';
    final svc = GroqService(apiKey: key, models: const ['openai/gpt-oss-20b']);
    try {
      final e = await svc.estimateFood('رز ابيض', FoodUnit.gram);
      // ignore: avoid_print
      print('A OK ${e.name} ${e.calories}');
    } on ScanException catch (e) {
      // ignore: avoid_print
      print('A FAIL ${e.kind.name} ${e.statusCode} ${e.rawBody}');
    }
  }, timeout: const Timeout(Duration(seconds: 40)));

  test('B: default model list', () async {
    final key = Platform.environment['GROQ_KEY'] ?? '';
    // ignore: avoid_print
    print('B defaultModels=${GroqService.defaultModels}');
    final svc = GroqService(apiKey: key);
    try {
      final e = await svc.estimateFood('رز ابيض', FoodUnit.gram);
      // ignore: avoid_print
      print('B OK ${e.name} ${e.calories}');
    } on ScanException catch (e) {
      // ignore: avoid_print
      print('B FAIL ${e.kind.name} ${e.statusCode} ${e.rawBody}');
    }
  }, timeout: const Timeout(Duration(seconds: 40)));
}
