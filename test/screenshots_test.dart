import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sahha/data/adaptive_calories.dart';
import 'package:sahha/data/date_utils.dart';
import 'package:sahha/data/food_repository.dart';
import 'package:sahha/data/gym_repository.dart';
import 'package:sahha/data/progress_repository.dart';
import 'package:sahha/data/models.dart';
import 'package:sahha/data/week_review.dart';
import 'package:sahha/data/settings_repository.dart';
import 'package:sahha/data/weight_repository.dart';
import 'package:sahha/features/gym/active_workout_screen.dart';
import 'package:sahha/data/food_cache.dart';
import 'package:sahha/data/food_units.dart';
import 'package:sahha/features/food/barcode_screen.dart';
import 'package:sahha/features/food/meal_form_screen.dart';
import 'package:sahha/services/food_lookup.dart';
import 'package:sahha/services/vision_service.dart';
import 'package:sahha/features/gym/exercise_detail_screen.dart';
import 'package:sahha/features/gym/exercise_edit_dialog.dart';
import 'package:sahha/features/gym/routine_form_screen.dart';
import 'package:sahha/features/home/home_shell.dart';
import 'package:sahha/features/progress/progress_screen.dart';
import 'package:sahha/features/settings/settings_screen.dart';
import 'package:sahha/l10n/app_strings.dart';
import 'package:sahha/state/app_state.dart';
import 'package:sahha/theme.dart';

Future<void> _font(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final path in paths) {
    final bytes = File(path).readAsBytesSync();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}

ThemeData _withFonts(ThemeData t) {
  const fallback = ['NotoArabic'];
  final applied = t.textTheme.apply(
    fontFamily: 'Roboto',
    fontFamilyFallback: fallback,
  );
  final base = t.copyWith(textTheme: applied);
  // Component themes captured their styles before the font was applied, so
  // give them the same fonts or the harness draws them with the test font.
  return base.copyWith(
    appBarTheme: base.appBarTheme.copyWith(titleTextStyle: applied.titleLarge),
    chipTheme: base.chipTheme.copyWith(labelStyle: applied.labelMedium),
    navigationBarTheme: base.navigationBarTheme.copyWith(
      labelTextStyle: WidgetStatePropertyAll(applied.labelMedium),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: (base.segmentedButtonTheme.style ?? const ButtonStyle()).copyWith(
        textStyle: WidgetStatePropertyAll(applied.labelMedium),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(textStyle: applied.titleSmall),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(textStyle: applied.titleSmall),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(textStyle: applied.labelMedium),
    ),
    snackBarTheme: base.snackBarTheme.copyWith(
      contentTextStyle: applied.bodyMedium,
    ),
    dialogTheme: base.dialogTheme.copyWith(
      titleTextStyle: applied.titleLarge,
      contentTextStyle: applied.bodyMedium,
    ),
  );
}

void main() {
  const mf = '/tmp/flutter/bin/cache/artifacts/material_fonts';
  setUpAll(() async {
    await _font('Roboto', [
      '$mf/Roboto-Regular.ttf',
      '$mf/Roboto-Medium.ttf',
      '$mf/Roboto-Bold.ttf',
    ]);
    await _font('MaterialIcons', ['$mf/MaterialIcons-Regular.otf']);
    const n = '/usr/share/fonts/truetype/noto/NotoSansArabic-';
    await _font('NotoArabic', [
      '${n}Regular.ttf',
      '${n}SemiBold.ttf',
      '${n}Bold.ttf',
    ]);
  });

  Exercise ex(int id, String en, String ar, String g) =>
      Exercise(id: id, nameEn: en, nameAr: ar, muscleGroup: g);

  Future<void> shoot(WidgetTester tester, String name) async {
    await tester.pumpAndSettle();
    final boundary = tester.firstRenderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('shot')),
    );
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 1.5);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      File('/tmp/shots/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
    });
  }

  AdaptiveState readyAdaptive(SettingsState settings) => AdaptiveState(settings)
    ..loading = false
    ..result = const AdaptiveResult(
      ready: true,
      windowDays: 21,
      loggedDays: 18,
      weightEntries: 6,
      weightSpanDays: 19,
      expenditure: 2640,
      avgIntake: 2050,
      trendKgPerWeek: -0.42,
      targetTraining: 2150,
      targetRest: 1950,
      expectedKgPerWeek: -0.45,
      confidence: 'medium',
    )
    ..latest = ExpenditurePoint(
      date: dateKey(DateTime.now().subtract(const Duration(days: 3))),
      expenditure: 2640,
      avgIntake: 2050,
      trendKgWeek: -0.42,
      targetTraining: 2150,
      targetRest: 1950,
      confidence: 'medium',
      loggedDays: 18,
      weightSpanDays: 19,
    );

  /// Progress photos and measurements for the shots, without a database.
  ProgressState previewProgress() {
    final state = ProgressState(ProgressRepository());
    state.photos = [
      ProgressPhoto(
        date: '2026-12-06',
        path: 'assets/exercise_media/Pushups_0.jpg',
      ),
      ProgressPhoto(
        date: '2026-11-29',
        path: 'assets/exercise_media/Pushups_0.jpg',
      ),
      ProgressPhoto(
        date: '2026-11-22',
        path: 'assets/exercise_media/Pushups_0.jpg',
      ),
    ];
    state.measurements = [
      Measurement(
        date: '2026-12-13',
        waist: 82.5,
        chest: 101,
        arm: 36.5,
        thigh: 57,
      ),
      Measurement(
        date: '2026-12-06',
        waist: 84,
        chest: 101.5,
        arm: 36,
        thigh: 57.5,
      ),
    ];
    state.loading = false;
    return state;
  }

  PlanState readyPlan(SettingsState settings) {
    final state = PlanState(settings);
    state.loading = false;
    return state;
  }

  Widget app(
    String lang,
    Brightness b,
    Widget home,
    SettingsState settings,
    FoodState food,
    GymState gym,
    WeightState weight, {
    AdaptiveState? adaptive,
  }) {
    S.setLang(lang);
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: settings),
        ChangeNotifierProvider.value(value: food),
        ChangeNotifierProvider.value(value: gym),
        ChangeNotifierProvider.value(value: weight),
        ChangeNotifierProvider.value(
          value: adaptive ?? readyAdaptive(settings),
        ),
        ChangeNotifierProvider<ProgressState>.value(value: previewProgress()),
        ChangeNotifierProvider<PlanState>.value(value: readyPlan(settings)),
      ],
      child: RepaintBoundary(
        key: const ValueKey('shot'),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          locale: Locale(lang),
          supportedLocales: const [Locale('en'), Locale('ar')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: _withFonts(AppTheme.light()),
          darkTheme: _withFonts(AppTheme.dark()),
          themeMode: b == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
          home: home,
        ),
      ),
    );
  }

  Future<void> run(
    WidgetTester tester,
    String lang,
    Brightness b, {
    required bool all,
  }) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final tag = '${lang}_${b == Brightness.dark ? 'dark' : 'light'}';

    final settings = SettingsState(SettingsRepository())
      ..settings = AppSettings(language: lang)
      ..ready = true;
    final now = DateTime.now();
    String d(int back) => dateKey(now.subtract(Duration(days: back)));
    final food = FoodState(FoodRepository())
      ..loading = false
      ..meals = [
        MealEntry(
          date: d(0),
          name: lang == 'ar' ? 'كشري' : 'Koshari',
          calories: 850,
          protein: 22,
          carbs: 140,
          fat: 22,
          createdAt: 'a',
        ),
        MealEntry(
          date: d(0),
          name: lang == 'ar' ? 'صدر فرخة مشوي' : 'Grilled chicken breast',
          calories: 220,
          protein: 42,
          carbs: 0,
          fat: 5,
          createdAt: 'b',
        ),
        MealEntry(
          date: d(0),
          name: lang == 'ar' ? 'زبادي' : 'Yogurt',
          calories: 100,
          protein: 6,
          carbs: 8,
          fat: 4,
          createdAt: 'c',
        ),
      ]
      ..last7 = [
        for (var i = 6; i >= 0; i--)
          DayCalories(d(i), 1700.0 + (i * 137) % 700),
      ]
      ..last14 = [
        for (var i = 13; i >= 0; i--)
          DayCalories(d(i), i == 2 ? 0 : 1800.0 + (i * 211) % 700),
      ]
      ..mealDays = {for (var i = 0; i < 28; i += 2) d(i)}
      ..weekTotals = [
        for (var i = 6; i >= 0; i--)
          DayTotals(
            date: d(i),
            calories: i == 2 ? 300 : 1900 + (i * 97) % 500,
            protein: i == 2 ? 12 : 130 + (i * 7) % 40,
          ),
      ]
      ..frequent = [
        FoodPer(
          key: 'koshari|gram',
          name: lang == 'ar' ? 'كشري' : 'Koshari',
          calories: 212,
          protein: 5.5,
          carbs: 35,
          fat: 5.5,
        ),
        FoodPer(
          key: 'yogurt|piece',
          name: lang == 'ar' ? 'زبادي' : 'Yogurt',
          calories: 100,
          protein: 6,
          carbs: 8,
          fat: 4,
          unit: FoodUnit.piece,
        ),
        FoodPer(
          key: 'chicken|gram',
          name: lang == 'ar' ? 'صدر فرخة' : 'Chicken breast',
          calories: 165,
          protein: 31,
          carbs: 0,
          fat: 3.6,
        ),
      ];
    final exs = [
      ex(1, 'Incline dumbbell press', 'ضغط دامبل مائل', 'صدر'),
      ex(2, 'Neutral lat pulldown', 'سحب ظهر محايد', 'ظهر'),
      ex(3, 'Cable lateral raise', 'رفع جانبي كابل', 'كتف'),
      ex(4, 'Dumbbell upright row', 'سحب عمودي دامبل', 'كتف'),
    ];
    final gym = _FakeGym(GymRepository())
      ..loading = false
      ..exercises = exs
      ..history = [
        Workout(
          id: 1,
          date: d(1),
          name: lang == 'ar'
              ? 'أرنولد يوم ٥ - كتف وذراع'
              : 'Arnold Day 5 - Shoulders & Arms',
          startedAt: now
              .subtract(const Duration(days: 1, hours: 1))
              .toIso8601String(),
          finishedAt: now.subtract(const Duration(days: 1)).toIso8601String(),
        ),
        Workout(
          id: 2,
          date: d(3),
          name: lang == 'ar' ? 'أرنولد يوم ٣ - رجل' : 'Arnold Day 3 - Legs',
          startedAt: now
              .subtract(const Duration(days: 3, hours: 1))
              .toIso8601String(),
          finishedAt: now.subtract(const Duration(days: 3)).toIso8601String(),
        ),
      ]
      ..weeklyVolume = [4200, 5100, 0, 6800, 7200, 6900, 8100, 7600]
      ..muscleSets = {'صدر': 8, 'ظهر': 10, 'كتف': 12, 'رجل': 6}
      ..weekStreak = 7
      ..workoutDates = {d(1), d(3), d(4), d(6), d(8)}
      ..routines = [
        Routine(
          id: 1,
          name: 'Arnold Day 1 - Chest & Back',
          nameAr: 'أرنولد يوم ١ - صدر وضهر',
          createdAt: 'x',
          items: [
            for (var i = 0; i < 4; i++)
              RoutineExercise(
                routineId: 1,
                exerciseId: exs[i].id!,
                orderIndex: i,
                exercise: exs[i],
              ),
          ],
        ),
        Routine(
          id: 2,
          name: 'Arnold Day 5 - Shoulders & Arms',
          nameAr: 'أرنولد يوم ٥ - كتف وذراع',
          createdAt: 'y',
          items: [
            for (var i = 2; i < 4; i++)
              RoutineExercise(
                routineId: 2,
                exerciseId: exs[i].id!,
                orderIndex: i,
                exercise: exs[i],
                supersetGroup: 1,
              ),
          ],
        ),
      ];
    final weight = WeightState(WeightRepository())
      ..entries = [
        for (var i = 0; i < 12; i++)
          WeightEntry(id: i, date: d(i * 3), kg: 100.0 - (11 - i) * 0.3),
      ];

    // Main tabs
    await tester.pumpWidget(
      app(lang, b, const HomeShell(), settings, food, gym, weight),
    );
    await shoot(tester, '${tag}_home');
    if (!all) return;
    await tester.tap(find.text(S.navFood));
    await shoot(tester, '${tag}_food');
    await tester.tap(find.text(S.navGym));
    await shoot(tester, '${tag}_gym');
    // Routine editor (its own row of exercises, like a real Arnold day).
    final routineEx = [
      ex(11, 'Arm circles', 'دوائر ذراع', 'كتف'),
      ex(12, 'Cat-cow stretch', 'كات كاو', 'ظهر'),
      ex(13, 'Incline dumbbell press', 'ضغط دامبل مائل', 'صدر'),
      ex(14, 'Neutral lat pulldown', 'سحب ظهر محايد', 'ظهر'),
      ex(15, 'Machine chest press', 'ضغط صدر جهاز', 'صدر'),
      ex(16, 'Wide grip T-bar row', 'سحب تي بار واسع', 'ظهر'),
      ex(17, 'Machine chest fly', 'تفريج صدر جهاز', 'صدر'),
      ex(18, 'High to low cable row', 'سحب كابل عالي', 'ظهر'),
    ];
    await tester.pumpWidget(
      app(
        lang,
        b,
        RoutineFormScreen(
          routine: Routine(
            id: 1,
            name: 'Arnold Day 1 - Chest & Back',
            nameAr: 'أرنولد يوم ١ - صدر وضهر',
            createdAt: 'x',
            items: [
              for (var i = 0; i < routineEx.length; i++)
                RoutineExercise(
                  routineId: 1,
                  exerciseId: routineEx[i].id!,
                  orderIndex: i,
                  targetSets: i < 2 ? 1 : 2,
                  targetReps: 12,
                  exercise: routineEx[i],
                ),
            ],
          ),
        ),
        settings,
        food,
        gym,
        weight,
      ),
    );
    await shoot(tester, '${tag}_routine_edit');
    await tester.pumpWidget(
      app(lang, b, const HomeShell(), settings, food, gym, weight),
    );
    await tester.tap(find.text(S.navGym));
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.history));
    await shoot(tester, '${tag}_gym_history');
    await tester.tap(find.text(S.navProgress));
    await shoot(tester, '${tag}_progress');
    await tester.scrollUntilVisible(
      find.text(S.progressPhotos),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await shoot(tester, '${tag}_progress_bottom');

    await tester.pumpWidget(
      app(
        lang,
        b,
        const ProgressScreen(),
        settings,
        food,
        gym,
        weight,
        adaptive: AdaptiveState(settings)
          ..loading = false
          ..result = const AdaptiveResult(
            ready: false,
            windowDays: 21,
            loggedDays: 6,
            weightEntries: 1,
            weightSpanDays: 0,
          ),
      ),
    );
    await shoot(tester, '${tag}_progress_need');

    await tester.pumpWidget(
      app(lang, b, const SettingsScreen(), settings, food, gym, weight),
    );
    await shoot(tester, '${tag}_settings');

    gym
      ..active = Workout(
        id: 9,
        routineId: 2,
        date: d(0),
        name: gym.routines[1].name,
        startedAt: now
            .subtract(const Duration(minutes: 24, seconds: 7))
            .toIso8601String(),
      )
      ..activeSets = [
        for (var e = 2; e < 4; e++)
          for (var i = 0; i < 3; i++)
            WorkoutSet(
              id: e * 10 + i,
              workoutId: 9,
              exerciseId: exs[e].id!,
              setIndex: i,
              reps: 12,
              weightKg: i == 0 ? 12.5 : 0,
              done: i == 0,
              exercise: exs[e],
            ),
      ]
      ..previousSets = {
        3: [
          WorkoutSet(
            workoutId: 1,
            exerciseId: 3,
            setIndex: 0,
            reps: 12,
            weightKg: 10,
          ),
        ],
      };
    await tester.pumpWidget(
      app(lang, b, const ActiveWorkoutScreen(), settings, food, gym, weight),
    );
    await shoot(tester, '${tag}_workout');

    // Add meal: type name + grams, fill automatically.
    Future<void> mealForm(
      String shot, {
      bool fail = false,
      bool fill = true,
    }) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        app(
          lang,
          b,
          MealFormScreen(lookupService: _FakeLookup(fail: fail)),
          settings,
          food,
          gym,
          weight,
        ),
      );
      await tester.pump();
      await tester.pump();
      await tester.enterText(
        find.byType(TextField).at(0),
        lang == 'ar' ? 'بيض مسلوق' : 'Boiled egg',
      );
      await tester.pump();
      await tester.pump();
      await tester.enterText(find.byType(TextField).at(1), '3');
      if (fill) {
        await tester.tap(find.byIcon(Icons.auto_awesome));
        await tester.pump();
        await tester.pump();
      }
      await shoot(tester, shot);
    }

    await mealForm('${tag}_meal_filled');
    // Barcode: the "not in the database" card, and the form it fills.
    await tester.pumpWidget(
      app(
        lang,
        b,
        Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(Gap.l),
              child: BarcodeMessageCard(
                title: S.t('barcodeNotFoundTitle'),
                body: S
                    .t('barcodeNotFoundBody')
                    .replaceAll('{code}', '6221035001234'),
                primaryLabel: S.t('barcodeTypeIt'),
                onPrimary: () {},
                secondaryLabel: S.t('barcodeScanAgain'),
                onSecondary: () {},
              ),
            ),
          ),
        ),
        settings,
        food,
        gym,
        weight,
      ),
    );
    await shoot(tester, '${tag}_barcode_card');
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      app(
        lang,
        b,
        const MealFormScreen(
          source: 'barcode',
          initialFood: FoodPer(
            key: 'barcode:3017620422003|g',
            name: 'Nutella · Ferrero',
            calories: 539,
            protein: 6.3,
            carbs: 57.5,
            fat: 30.9,
          ),
        ),
        settings,
        food,
        gym,
        weight,
      ),
    );
    await tester.pump();
    await tester.pump();
    await shoot(tester, '${tag}_barcode_form');
    await mealForm('${tag}_meal_error', fail: true);
    await mealForm('${tag}_meal_empty', fill: false);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      app(
        lang,
        b,
        MealFormScreen(
          estimate: MealEstimate(
            name: lang == 'ar' ? 'طعمية (٥ قطع)' : 'Taameya (falafel), 5 pcs',
            calories: 290,
            protein: 10,
            carbs: 32,
            fat: 14,
          ),
          source: 'dish',
          servingLabel: lang == 'ar' ? '٥ قطع' : '5 pieces',
        ),
        settings,
        food,
        gym,
        weight,
      ),
    );
    await tester.pump();
    await tester.enterText(find.byType(TextField).at(1), '2');
    await tester.pump();
    await shoot(tester, '${tag}_meal_portions');
    // Exercise guide pages (periodic cross-fade timer: pump, never settle).
    Future<void> detail(Exercise e, String name) async {
      await tester.pumpWidget(
        app(
          lang,
          b,
          ExerciseDetailScreen(exercise: e),
          settings,
          food,
          gym,
          weight,
        ),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 400)),
      );
      await tester.pump(const Duration(milliseconds: 200));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 400)),
      );
      await tester.pump(const Duration(milliseconds: 200));
      final boundary = tester.firstRenderObject<RenderRepaintBoundary>(
        find.byKey(const ValueKey('shot')),
      );
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 1.5);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        File('/tmp/shots/$name.png')
            .writeAsBytesSync(data!.buffer.asUint8List());
      });
      // The lower half of the About tab: muscle chips and how-to.
      await tester.drag(find.byType(ListView).first, const Offset(0, -520));
      await tester.pump(const Duration(milliseconds: 500));
      final bAbout = tester.firstRenderObject<RenderRepaintBoundary>(
        find.byKey(const ValueKey('shot')),
      );
      await tester.runAsync(() async {
        final img = await bAbout.toImage(pixelRatio: 1.5);
        final d = await img.toByteData(format: ui.ImageByteFormat.png);
        File('/tmp/shots/${name}_about2.png')
            .writeAsBytesSync(d!.buffer.asUint8List());
      });
      // The other three tabs, so all four are checked visually.
      for (var i = 0; i < 3; i++) {
        final tab = [S.tabHistory, S.tabProgress, S.tabRecords][i];
        await tester.tap(find.text(tab));
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 500));
        final b2 = tester.firstRenderObject<RenderRepaintBoundary>(
          find.byKey(const ValueKey('shot')),
        );
        await tester.runAsync(() async {
          final img = await b2.toImage(pixelRatio: 1.5);
          final d = await img.toByteData(format: ui.ImageByteFormat.png);
          File('/tmp/shots/${name}_tab${i + 1}.png')
              .writeAsBytesSync(d!.buffer.asUint8List());
        });
      }
      await tester.pumpWidget(const SizedBox());
    }

    await detail(exs[0], '${tag}_detail');
    File('assets/exercise_media/Pushups_0.jpg').copySync('/tmp/own_photo.jpg');
    final edited = Exercise(
      id: 1,
      nameEn: 'Incline dumbbell press',
      nameAr: 'ضغط دامبل مائل',
      muscleGroup: 'صدر',
      equipment: 'dumbbell',
      seedKey: 'Incline dumbbell press',
      photoPath: '/tmp/own_photo.jpg',
      secondary: const ['كتف', 'ترايسبس'],
      notes: lang == 'ar'
          ? 'نزّل ببطء\nمتفردش الكوع كله'
          : 'Lower slowly\nDon\'t lock the elbows',
    );
    await detail(edited, '${tag}_detail_custom');
    await tester.pumpWidget(
      app(
        lang,
        b,
        ExerciseEditScreen(exercise: edited),
        settings,
        food,
        gym,
        weight,
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await shoot(tester, '${tag}_edit');
    tester.view.physicalSize = const Size(390 * 2, 1500 * 2);
    await tester.pumpWidget(
      app(
        lang,
        b,
        ExerciseEditScreen(exercise: edited),
        settings,
        food,
        gym,
        weight,
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await shoot(tester, '${tag}_edit_full');
    await detail(ex(9, 'My custom move', 'حركتي', 'صدر'), '${tag}_detail_none');
  }

  testWidgets('ar light', (t) => run(t, 'ar', Brightness.light, all: true));
  testWidgets('ar dark', (t) => run(t, 'ar', Brightness.dark, all: true));
  testWidgets('en light', (t) => run(t, 'en', Brightness.light, all: false));
  testWidgets('en dark', (t) => run(t, 'en', Brightness.dark, all: true));
}

class _FakeLookup extends FoodLookupService {
  _FakeLookup({this.fail = false}) : super(apiKey: '', models: const []);
  final bool fail;

  @override
  Future<List<FoodPer>> savedFoods() async => [
    FoodPer(
      key: 'a',
      name: 'كشري',
      calories: 154,
      protein: 4,
      carbs: 25,
      fat: 4,
      isSaved: true,
    ),
    FoodPer(
      key: 'b',
      name: 'بيض',
      calories: 78,
      protein: 6,
      carbs: 1,
      fat: 5,
      unit: FoodUnit.piece,
      gramsPerUnit: 50,
      isSaved: true,
    ),
    FoodPer(
      key: 'c',
      name: 'Milk',
      calories: 65,
      protein: 3,
      carbs: 5,
      fat: 3,
      unit: FoodUnit.ml,
      isSaved: true,
    ),
    FoodPer(
      key: 'd',
      name: 'Oats',
      calories: 380,
      protein: 13,
      carbs: 66,
      fat: 7,
      isSaved: true,
    ),
  ];

  @override
  Future<FoodUnit> suggestUnit(String name) async => FoodUnit.suggest(name);

  @override
  Future<FoodLookupResult> lookup(String name, FoodUnit unit) async {
    if (fail) throw ScanException(ScanErrorKind.network);
    return FoodLookupResult(
      FoodPer(
        key: name,
        name: name,
        calories: 78,
        protein: 6.3,
        carbs: 0.6,
        fat: 5.3,
        unit: unit,
        gramsPerUnit: 50,
      ),
      fromCache: false,
    );
  }
}

class _FakeGym extends GymState {
  _FakeGym(super.repo);

  @override
  Future<List<ExerciseSession>> sessionsFor(int exerciseId) async {
    final now = DateTime.now();
    return [
      for (var i = 0; i < 4; i++)
        ExerciseSession(
          workoutId: i,
          date: dateKey(now.subtract(Duration(days: 3 + i * 4))),
          startedAt: now.toIso8601String(),
          sets: [
            for (var k = 0; k < 3; k++)
              WorkoutSet(
                workoutId: i,
                exerciseId: exerciseId,
                setIndex: k,
                // Uneven on purpose: a real week is not a straight line.
                reps: [12, 10, 11, 9][i] - k,
                weightKg: [17.5, 15, 16.25, 12.5][i] - k * 1.25,
                done: k == 0,
              ),
          ],
        ),
    ];
  }

  @override
  Future<Exercise?> exerciseById(int id) async => null;

  @override
  Future<bool> exerciseNameTaken(Exercise e) async => false;

  @override
  Future<WorkoutSet?> bestSetFor(int exerciseId) async => WorkoutSet(
    workoutId: 1,
    exerciseId: exerciseId,
    setIndex: 0,
    reps: 12,
    weightKg: 17.5,
  );
}
