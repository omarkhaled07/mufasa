import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahha/data/arnold_program.dart';
import 'package:sahha/data/exercise_info.dart';
import 'package:sahha/data/home_program.dart';
import 'package:sahha/data/models.dart';
import 'package:sahha/data/seed_data.dart';
import 'package:sahha/features/gym/exercise_guide.dart';
import 'package:sahha/l10n/app_strings.dart';

/// The illustration is the part he complained about: an exercise page used to
/// open with an empty box because the artwork was never in the APK. These tests
/// hold both halves of the fix - the files ship, and the page renders them.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // The page loads the exercise back from the repository by id, so the
  // fixture needs the ids the database would have given them.
  final seed = [
    ...SeedData.defaultExercises,
    ...ArnoldProgram.extraExercises,
    ...HomeProgram.exercises,
  ];
  final all = [
    for (var i = 0; i < seed.length; i++)
      Exercise(
        id: i + 1,
        nameEn: seed[i].nameEn,
        nameAr: seed[i].nameAr,
        muscleGroup: seed[i].muscleGroup,
        equipment: seed[i].equipment,
        seedKey: seed[i].nameEn,
      ),
  ];

  Future<Map<String, ExerciseInfo>> guide() async {
    final infos = <String, ExerciseInfo>{};
    for (final e in all) {
      final info = await ExerciseGuide.forName(e.nameEn);
      if (info != null) infos[e.nameEn] = info;
    }
    return infos;
  }

  test('every exercise that ships a guide ships its pictures too', () async {
    final infos = await guide();
    expect(infos, isNotEmpty);
    final missing = <String>[];
    for (final entry in infos.entries) {
      for (final path in entry.value.imagePaths) {
        if (!File(path).existsSync()) missing.add('${entry.key} -> $path');
      }
    }
    expect(
      missing,
      isEmpty,
      reason:
          'these guide images are referenced but not in assets: '
          '${missing.join(', ')}',
    );
  });

  test('the gym movements have two pictures each', () async {
    final infos = await guide();
    for (final name in [
      'Barbell bench press',
      'Lat pulldown',
      'Leg press',
      'Push-up',
    ]) {
      final info = infos[name];
      expect(info, isNotNull, reason: '$name has no guide entry');
      expect(info!.images, 2, reason: '$name should have two positions');
      for (final path in info.imagePaths) {
        expect(File(path).existsSync(), isTrue, reason: path);
      }
    }
  });

  test(
    'every home movement has a guide with steps in both languages',
    () async {
      final infos = await guide();
      for (final e in HomeProgram.exercises) {
        final info = infos[e.nameEn];
        expect(info, isNotNull, reason: '${e.nameEn} has no guide entry');
        expect(info!.instructions, isNotEmpty, reason: e.nameEn);
        expect(
          info.instructionsAr,
          isNotEmpty,
          reason: '${e.nameEn} has no Arabic steps',
        );
        expect(info.stepsFor(true), info.instructionsAr);
        expect(info.stepsFor(false), info.instructions);
        // Either it has two positions that exist on disk, or it says so.
        if (info.images > 0) {
          for (final path in info.imagePaths) {
            expect(File(path).existsSync(), isTrue, reason: path);
          }
        }
      }
    },
  );

  test(
    'the home movements that have photos are the ones mapped to them',
    () async {
      final infos = await guide();
      final withPhotos = [
        for (final e in HomeProgram.exercises)
          if ((infos[e.nameEn]?.images ?? 0) > 0) e.nameEn,
      ];
      expect(withPhotos.length, 8);
      expect(withPhotos, contains('Chair squat'));
      expect(withPhotos, contains('Incline push-up (chair)'));
      expect(withPhotos, contains('Mountain climber'));
    },
  );

  test('every movement in the app has Arabic steps', () async {
    // The Arabic page must never fall back to the English how-to text.
    for (final name in <String>{
      ...SeedData.defaultExercises.map((e) => e.nameEn),
      ...ArnoldProgram.extraExercises.map((e) => e.nameEn),
      ...HomeProgram.exercises.map((e) => e.nameEn),
    }) {
      final info = await ExerciseGuide.forName(name);
      if (info == null) continue;
      expect(info.instructionsAr, isNotEmpty, reason: name);
      expect(info.stepsAreEnglish, isFalse, reason: name);
      for (final step in info.instructionsAr) {
        expect(step.trim(), isNotEmpty, reason: name);
        expect(
          RegExp(r'[A-Za-z]{4,}').hasMatch(step),
          isFalse,
          reason: '$name has a step with Latin text: $step',
        );
      }
    }
  });

  testWidgets('every referenced picture loads from the bundle and decodes',
      (tester) async {
    final paths = <String>{};
    for (final name in <String>{
      ...SeedData.defaultExercises.map((e) => e.nameEn),
      ...ArnoldProgram.extraExercises.map((e) => e.nameEn),
      ...HomeProgram.exercises.map((e) => e.nameEn),
    }) {
      final info = await ExerciseGuide.forName(name);
      if (info != null) paths.addAll(info.imagePaths);
    }
    expect(paths.length, greaterThan(140));
    await tester.runAsync(() async {
      for (final path in paths) {
        final data = await rootBundle.load(path);
        expect(data.lengthInBytes, greaterThan(1000), reason: path);
        final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
        final frame = await codec.getNextFrame();
        expect(frame.image.width, greaterThan(100), reason: path);
        frame.image.dispose();
      }
    });
  });

  testWidgets('the illustration renders for a gym movement', (tester) async {
    await _pumpMedia(tester, 'Barbell bench press');
    final image = tester.widget<Image>(find.byType(Image).first);
    final provider = image.image;
    expect(provider, isA<AssetImage>());
    expect(
      (provider as AssetImage).assetName,
      'assets/exercise_media/Barbell_Bench_Press_-_Medium_Grip_0.jpg',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('the illustration renders for a newly added home movement', (
    tester,
  ) async {
    await _pumpMedia(tester, 'Chair squat');
    final image = tester.widget<Image>(find.byType(Image).first);
    expect(
      (image.image as AssetImage).assetName,
      'assets/exercise_media/Bodyweight_Squat_0.jpg',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'a home movement without a photo says so instead of going blank',
    (tester) async {
      await _pumpMedia(tester, 'Wall sit');
      expect(find.text(S.t('noPhotoForMovement')), findsOneWidget);
      expect(find.byType(Image), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('the Arabic steps are the ones shown in Arabic', (tester) async {
    final info = await ExerciseGuide.forName('Chair squat');
    expect(info, isNotNull);
    expect(info!.stepsFor(true), isNot(equals(info.instructions)));
    expect(info.stepsFor(true).first, contains('كرسي'));
  });
}

/// Pumps just the media box, which is what the exercise page shows at the top.
Future<void> _pumpMedia(WidgetTester tester, String name) async {
  final info = await ExerciseGuide.forName(name);
  expect(info, isNotNull, reason: '$name has no guide entry');
  S.setLang('ar');
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(body: ExerciseMedia(info: info)),
    ),
  );
  await tester.pump();
}
