import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahha/data/food_cache.dart';
import 'package:sahha/data/food_units.dart';
import 'package:sahha/features/food/meal_form_screen.dart';
import 'package:sahha/l10n/app_strings.dart';
import 'package:sahha/services/food_lookup.dart';
import 'package:sahha/services/groq_service.dart';
import 'package:sahha/services/vision_service.dart';

/// An in-memory stand-in for the phone database, so the real network path can
/// run in a test without sqflite.
class _MemoryCache extends FoodCache {
  final Map<String, FoodPer> _items = {};

  @override
  Future<FoodPer?> find(String name, FoodUnit unit) async =>
      _items[FoodCache.keyFor(name, unit)];

  @override
  Future<FoodPer?> byKey(String key) async => _items[key];

  @override
  Future<void> put(FoodPer food) async => _items[food.key] = food;

  @override
  Future<void> touch(int id) async {}

  @override
  Future<List<FoodPer>> saved() async => _items.values.toList();

  @override
  Future<FoodUnit?> preferredUnit(String name) async => null;

  @override
  Future<void> setPreferredUnit(String name, FoodUnit unit) async {}

  @override
  Future<void> remove(FoodPer food) async => _items.remove(food.key);
}

String get _groqKey => Platform.environment['GROQ_KEY'] ?? '';

void main() {
  // The widget-test binding replaces HttpClient with a stub that answers 400
  // to everything. These tests are here to hit the real endpoints, so the
  // stub is removed for them.
  setUp(() => HttpOverrides.global = null);

  // 1. The real call, with the real key, to the real endpoint.
  test('the real Groq call returns macros for a real food', () async {
    if (_groqKey.isEmpty) return;
    final svc = GroqService(apiKey: _groqKey);
    try {
      final e = await svc.estimateFood('رز ابيض', FoodUnit.gram);
      // ignore: avoid_print
      print('GROQ ANSWER: name=${e.name} kcal=${e.calories}');
      expect(e.calories, greaterThan(0));
    } on ScanException catch (err) {
      // ignore: avoid_print
      print('GROQ FAILED: ${err.kind.name} status=${err.statusCode} '
          'model=${err.model} body=${err.rawBody} cause=${err.cause}');
      rethrow;
    }
    final e = await svc.estimateFood('رز ابيض', FoodUnit.gram);
    // ignore: avoid_print
    print('GROQ ANSWER: name=${e.name} kcal=${e.calories} '
        'p=${e.protein} c=${e.carbs} f=${e.fat}');
    expect(e.calories, greaterThan(0));
    expect(e.name.trim(), isNotEmpty);
  }, timeout: const Timeout(Duration(seconds: 60)), skip: _groqKey.isEmpty);

  // 2. The whole fill, in the real form widget, with the real service.
  testWidgets('typing a food and pressing fill puts values in the fields',
      (tester) async {
    if (_groqKey.isEmpty) return;
    S.setLang('ar');
    final lookup = FoodLookupService(
      apiKey: '',
      models: const ['gemini-4-hydrogen'],
      groqApiKey: _groqKey,
      cache: _MemoryCache(),
    );
    await tester.pumpWidget(
      MaterialApp(home: MealFormScreen(lookupService: lookup)),
    );
    await tester.pump();
    await tester.enterText(find.byType(TextField).first, 'رز ابيض');
    await tester.enterText(find.byType(TextField).at(1), '250');
    await tester.pump();
    await tester.runAsync(() async {
      await tester.tap(find.text(S.fillAuto));
      // let the real request run
      await Future<void>.delayed(const Duration(seconds: 15));
    });
    await tester.pump();
    final texts = tester
        .widgetList<TextField>(find.byType(TextField))
        .map((f) => f.controller?.text ?? '')
        .toList();
    // ignore: avoid_print
    print('FIELDS AFTER FILL: $texts');
    final calories = double.tryParse(texts[2].isEmpty ? '0' : texts[2]) ?? 0;
    // 250 g of cooked white rice is roughly 325 kcal; anything outside this
    // band means the fill produced a nonsense number.
    expect(calories, greaterThan(100),
        reason: 'the fill must put calories into the form');
    expect(calories, lessThan(1000),
        reason: '250 g of rice must not come out in the tens of thousands');
    expect(texts[0], 'رز ابيض');
  }, timeout: const Timeout(Duration(seconds: 90)), skip: _groqKey.isEmpty);
}
