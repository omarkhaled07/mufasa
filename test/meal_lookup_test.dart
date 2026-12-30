import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahha/data/food_cache.dart';
import 'package:sahha/data/food_units.dart';
import 'package:sahha/features/food/meal_form_screen.dart';
import 'package:sahha/l10n/app_strings.dart';
import 'package:sahha/services/food_lookup.dart';
import 'package:sahha/services/vision_service.dart';

FoodPer _food(String name) => FoodPer(
      key: FoodCache.keyFor(name, FoodUnit.gram),
      name: name,
      calories: 120,
      protein: 5,
      carbs: 20,
      fat: 2,
    );

class _FailingLookup extends FoodLookupService {
  _FailingLookup(this.error) : super(apiKey: 'k', models: const ['m']);

  final ScanException error;

  @override
  Future<List<FoodPer>> savedFoods() async => const [];

  @override
  Future<FoodLookupResult> lookup(String name, FoodUnit unit) async =>
      throw error;
}

void main() {
  test('a pasted key loses the line breaks and spaces it came with', () {
    const raw = '  AIzaSyTEST\nkey\r\n';
    expect(VisionService.normalizeKey(raw), 'AIzaSyTESTkey');
    expect(VisionService.keyHadStrayCharacters(raw), isTrue);
  });

  test('an invisible character in the key is caught before it is sent', () {
    const raw = 'AIza\u200bSyTEST\u00a0';
    expect(VisionService.normalizeKey(raw), 'AIzaSyTEST');
    expect(VisionService.keyHadStrayCharacters(raw), isTrue);
  });

  test('a clean key is left exactly as it is', () {
    const raw = 'AIzaSyTEST-1234_abcd';
    expect(VisionService.normalizeKey(raw), raw);
    expect(VisionService.keyHadStrayCharacters(raw), isFalse);
  });

  test('a header failure is reported as a key problem, not a dead network', () {
    final text = lookupErrorText(
      ScanException(
        ScanErrorKind.network,
        cause: 'Invalid header field value',
      ),
    );
    expect(text, contains(S.errKeyChars));
    expect(text, isNot(contains(S.errNetwork)));
  });

  test('a real connection failure still says the connection failed', () {
    final text = lookupErrorText(
      ScanException(
        ScanErrorKind.network,
        cause: "Failed host lookup: 'generativelanguage.googleapis.com'",
      ),
    );
    expect(text, contains(S.errNetwork));
  });

  testWidgets('tapping a saved food opens the form with its name filled',
      (tester) async {
    S.setLang('ar');
    await tester.pumpWidget(
      MaterialApp(
        home: MealFormScreen(
          initialFood: _food('فول وطعمية'),
          source: 'quick',
          lookupService: _FailingLookup(ScanException(ScanErrorKind.network)),
        ),
      ),
    );
    await tester.pump();
    final fields = tester
        .widgetList<TextField>(find.byType(TextField))
        .map((f) => f.controller?.text ?? '')
        .toList();
    expect(fields, contains('فول وطعمية'));
    // and the known macros came along too
    expect(fields, contains('120'));
  });

  testWidgets('a failed lookup shows what actually broke', (tester) async {
    S.setLang('en');
    await tester.pumpWidget(
      MaterialApp(
        home: MealFormScreen(
          source: 'manual',
          lookupService: _FailingLookup(
            ScanException(
              ScanErrorKind.network,
              cause: 'Invalid header field value',
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.enterText(find.byType(TextField).first, 'koshari');
    await tester.enterText(find.byType(TextField).at(1), '300');
    await tester.tap(find.text(S.fillAuto));
    await tester.pumpAndSettle();
    expect(find.textContaining('Invalid header field value'), findsOneWidget);
  });
}
