import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sahha/l10n/app_strings.dart';
import 'package:sahha/data/arnold_program.dart';
import 'package:sahha/data/seed_data.dart';
import 'package:sahha/data/settings_repository.dart';
import 'package:sahha/services/vision_service.dart';
import 'package:sahha/widgets/common.dart';

void main() {
  test('parseNum handles Arabic digits and comma decimals', () {
    expect(parseNum('٢٥'), 25);
    expect(parseNum('7,5'), 7.5);
    expect(parseNum('abc'), 0);
  });

  test('scan without a key fails with the noKey kind', () async {
    final service = VisionService(apiKey: '');
    expect(
      () => service.estimateMeal(Uint8List(0)),
      throwsA(
        isA<ScanException>().having((e) => e.kind, 'kind', ScanErrorKind.noKey),
      ),
    );
  });

  test('every Arnold routine exercise exists in the library', () {
    final names = {
      ...SeedData.defaultExercises.map((e) => e.nameEn),
      ...ArnoldProgram.extraExercises.map((e) => e.nameEn),
    };
    for (final routine in ArnoldProgram.routines) {
      for (final item in routine.items) {
        expect(
          names.contains(item.exerciseEn),
          isTrue,
          reason: 'missing exercise: ${item.exerciseEn}',
        );
      }
    }
    expect(ArnoldProgram.routines.length, 5);
  });

  test('strings exist in both languages', () {
    S.setLang('en');
    expect(S.navHome, isNotEmpty);
    expect(S.muscle('صدر'), 'Chest');
    S.setLang('ar');
    expect(S.isAr, isTrue);
    expect(S.muscle('صدر'), 'صدر');
    S.setLang('en');
  });

  test('rest-day and training-day goals switch by weekday', () {
    const settings = AppSettings(calorieGoal: 2500, restCalorieGoal: 2000);
    final saturday = DateTime(2026, 12, 5); // training day in the default split
    final tuesday = DateTime(2026, 12, 8); // rest day
    expect(settings.calorieGoalFor(saturday), 2500);
    expect(settings.calorieGoalFor(tuesday), 2000);
  });

  test('new 0.4.0 strings exist in both languages', () {
    for (final lang in ['en', 'ar']) {
      S.setLang(lang);
      for (final k in [
        'supersetLabel',
        'repeatLast',
        'bodyWeight',
        'deloadBody',
        'wd1',
        'wd7',
        'restDayTag',
      ]) {
        expect(S.t(k), isNot(k), reason: '$lang missing $k');
      }
    }
    S.setLang('en');
  });
}

// Added in 0.3.0: the preloaded Arnold routines must only reference exercises
// that exist in the library, otherwise seeding would silently drop them.
