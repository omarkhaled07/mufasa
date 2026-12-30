import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahha/data/food_cache.dart';
import 'package:sahha/data/food_units.dart';
import 'package:sahha/features/food/meal_form_screen.dart';
import 'package:sahha/l10n/app_strings.dart';
import 'package:sahha/services/food_lookup.dart';
import 'package:sahha/services/vision_service.dart';

class _MemoryCache extends FoodCache {
  _MemoryCache(this.items);
  final List<FoodPer> items;

  @override
  Future<FoodPer?> find(String name, FoodUnit unit) async => null;

  @override
  Future<FoodPer?> byKey(String key) async => null;

  @override
  Future<void> put(FoodPer food) async {}

  @override
  Future<void> touch(int id) async {}

  @override
  Future<List<FoodPer>> saved() async => items;

  @override
  Future<FoodUnit?> preferredUnit(String name) async => null;

  @override
  Future<void> setPreferredUnit(String name, FoodUnit unit) async {}

  @override
  Future<void> remove(FoodPer food) async {}
}

FoodPer _food(String name, double kcal) => FoodPer(
      key: FoodCache.keyFor(name, FoodUnit.gram),
      name: name,
      calories: kcal,
      protein: 5,
      carbs: 20,
      fat: 2,
    );

void main() {
  testWidgets('with no key at all the form still takes typed values',
      (tester) async {
    S.setLang('ar');
    final lookup = FoodLookupService(
      apiKey: '',
      models: const ['m'],
      cache: _MemoryCache(const []),
    );
    await tester.pumpWidget(
      MaterialApp(home: MealFormScreen(lookupService: lookup)),
    );
    await tester.pump();
    await tester.enterText(find.byType(TextField).first, 'كشري');
    await tester.enterText(find.byType(TextField).at(1), '300');
    await tester.enterText(find.byType(TextField).at(2), '450');
    await tester.pump();
    await tester.tap(find.text(S.fillAuto));
    await tester.pumpAndSettle();
    final texts = tester
        .widgetList<TextField>(find.byType(TextField))
        .map((f) => f.controller?.text ?? '')
        .toList();
    expect(texts[0], 'كشري');
    expect(texts[1], '300');
    expect(texts[2], '450');
    // and it says what to do instead of a blank screen
    expect(find.textContaining(S.lookupFailedManual), findsOneWidget);
  });

  testWidgets('My foods lists the saved foods and one tap fills the form',
      (tester) async {
    S.setLang('ar');
    final lookup = FoodLookupService(
      apiKey: '',
      models: const ['m'],
      cache: _MemoryCache([_food('فول', 300), _food('جبنة', 250)]),
    );
    await tester.pumpWidget(
      MaterialApp(home: MealFormScreen(lookupService: lookup)),
    );
    await tester.pumpAndSettle();
    expect(find.text('فول'), findsWidgets);
    expect(find.text('جبنة'), findsWidgets);
    await tester.tap(find.text('فول').first);
    await tester.pumpAndSettle();
    final texts = tester
        .widgetList<TextField>(find.byType(TextField))
        .map((f) => f.controller?.text ?? '')
        .toList();
    expect(texts.first, 'فول');
  });

  test('the scan path still keeps its long timeout', () {
    expect(VisionService.timeout.inSeconds, greaterThanOrEqualTo(60));
  });
}
