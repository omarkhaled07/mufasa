import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:shared_preferences/shared_preferences.dart';

import '../services/vision_service.dart';

import 'shift.dart';

/// User settings kept on the device only (shared_preferences).
class AppSettings {
  final String geminiApiKey;

  /// Optional second provider for text lookups (Groq, free tier).
  final String groqApiKey;
  final double calorieGoal;
  final double proteinGoal;
  final double carbsGoal;
  final double fatGoal;

  /// Calorie goal on rest days; the regular goal applies on training days.
  final double restCalorieGoal;

  /// Training weekdays using DateTime numbering (Mon=1 .. Sun=7).
  /// Defaults to Omar's split: Sat/Sun/Mon/Wed/Thu.
  final Set<int> trainingDays;

  /// Week (Monday's dateKey) whose deload banner was dismissed, if any.
  final String deloadDismissedWeek;

  /// 'en' or 'ar'.
  final String language;

  /// Optional comma-separated Gemini model names; empty means the built-in list.
  final String visionModels;

  /// Monday dateKey of the last weekly check-in, or '' when never answered.
  final String checkInWeek;

  /// The last weekly coach note and the Monday of the week it belongs to.
  final String coachNote;
  final String coachNoteWeek;

  /// When on, the weekly estimate moves the calorie goals for the user.
  final bool adaptiveEnabled;

  /// 'lose', 'maintain' or 'gain'.
  final String goalMode;

  /// 'gentle', 'steady' or 'fast'.
  final String goalPace;

  /// Shift times and the shift-day calorie adjustment.
  final ShiftSettings shift;

  const AppSettings({
    this.geminiApiKey = '',
    this.groqApiKey = '',
    this.calorieGoal = 2200,
    this.proteinGoal = 150,
    this.carbsGoal = 220,
    this.fatGoal = 70,
    this.restCalorieGoal = 2000,
    this.trainingDays = const {1, 3, 5, 6, 7},
    this.deloadDismissedWeek = '',
    this.language = 'en',
    this.visionModels = '',
    this.checkInWeek = '',
    this.coachNote = '',
    this.coachNoteWeek = '',
    this.adaptiveEnabled = true,
    this.goalMode = 'lose',
    this.goalPace = 'steady',
    this.shift = ShiftSettings.defaults,
  });

  static const AppSettings defaults = AppSettings();

  bool isTrainingDay(DateTime day) => trainingDays.contains(day.weekday);

  /// Target weight change per week, from the goal and the pace picked.
  double get paceKgPerWeek {
    if (goalMode == 'maintain') return 0;
    const lose = {'gentle': 0.25, 'steady': 0.5, 'fast': 0.75};
    const gain = {'gentle': 0.125, 'steady': 0.25, 'fast': 0.35};
    final table = goalMode == 'gain' ? gain : lose;
    return table[goalPace] ?? 0.5;
  }

  /// The calorie goal that applies on [day].
  double calorieGoalFor(DateTime day) =>
      isTrainingDay(day) ? calorieGoal : restCalorieGoal;

  AppSettings copyWith({
    String? geminiApiKey,
    String? groqApiKey,
    double? calorieGoal,
    double? proteinGoal,
    double? carbsGoal,
    double? fatGoal,
    double? restCalorieGoal,
    Set<int>? trainingDays,
    String? deloadDismissedWeek,
    String? language,
    String? visionModels,
    String? checkInWeek,
    String? coachNote,
    String? coachNoteWeek,
    bool? adaptiveEnabled,
    String? goalMode,
    String? goalPace,
    ShiftSettings? shift,
  }) => AppSettings(
    geminiApiKey: geminiApiKey ?? this.geminiApiKey,
    // These four were accepted by copyWith and then dropped on the floor, so
    // saving settings silently wiped the Groq key and the weekly coach note.
    groqApiKey: groqApiKey ?? this.groqApiKey,
    checkInWeek: checkInWeek ?? this.checkInWeek,
    coachNote: coachNote ?? this.coachNote,
    coachNoteWeek: coachNoteWeek ?? this.coachNoteWeek,
    calorieGoal: calorieGoal ?? this.calorieGoal,
    proteinGoal: proteinGoal ?? this.proteinGoal,
    carbsGoal: carbsGoal ?? this.carbsGoal,
    fatGoal: fatGoal ?? this.fatGoal,
    restCalorieGoal: restCalorieGoal ?? this.restCalorieGoal,
    trainingDays: trainingDays ?? this.trainingDays,
    deloadDismissedWeek: deloadDismissedWeek ?? this.deloadDismissedWeek,
    language: language ?? this.language,
    visionModels: visionModels ?? this.visionModels,
    adaptiveEnabled: adaptiveEnabled ?? this.adaptiveEnabled,
    goalMode: goalMode ?? this.goalMode,
    goalPace: goalPace ?? this.goalPace,
    shift: shift ?? this.shift,
  );

  bool get hasApiKey => geminiApiKey.trim().isNotEmpty;

  bool get hasGroqKey => groqApiKey.trim().isNotEmpty;
}

class SettingsRepository {
  static const _kApiKey = 'gemini_api_key';
  static const _kGroqKey = 'groq_api_key';
  static const _kCalories = 'goal_calories';
  static const _kProtein = 'goal_protein';
  static const _kCarbs = 'goal_carbs';
  static const _kFat = 'goal_fat';
  static const _kRestCalories = 'goal_calories_rest';
  static const _kTrainingDays = 'training_days';
  static const _kDeloadDismissed = 'deload_dismissed_week';
  static const _kLanguage = 'ui_language';
  static const _kVisionModels = 'vision_models';
  static const _kAdaptive = 'adaptive_enabled';
  static const _kGoalMode = 'goal_mode';
  static const _kGoalPace = 'goal_pace';
  static const _kCheckInWeek = 'checkin_week';
  static const _kCoachNote = 'coach_note';
  static const _kCoachNoteWeek = 'coach_note_week';
  static const _kShift = 'shift_settings';

  /// A key can also be injected at build time:
  /// flutter run --dart-define=GEMINI_API_KEY=...
  static const String _envApiKey = String.fromEnvironment('GEMINI_API_KEY');

  /// Arabic phones start in Arabic, everything else in English.
  static String deviceLanguage() {
    if (kIsWeb) return 'en';
    try {
      return Platform.localeName.toLowerCase().startsWith('ar') ? 'ar' : 'en';
    } catch (_) {
      return 'en';
    }
  }

  Future<AppSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = (prefs.getString(_kApiKey) ?? '').trim();
    final daysRaw = prefs.getString(_kTrainingDays) ?? '';
    final days = daysRaw
        .split(',')
        .map(int.tryParse)
        .whereType<int>()
        .where((d) => d >= 1 && d <= 7)
        .toSet();
    return AppSettings(
      geminiApiKey: stored.isNotEmpty ? stored : _envApiKey,
      groqApiKey: prefs.getString(_kGroqKey) ?? '',
      calorieGoal:
          prefs.getDouble(_kCalories) ?? AppSettings.defaults.calorieGoal,
      proteinGoal:
          prefs.getDouble(_kProtein) ?? AppSettings.defaults.proteinGoal,
      carbsGoal: prefs.getDouble(_kCarbs) ?? AppSettings.defaults.carbsGoal,
      fatGoal: prefs.getDouble(_kFat) ?? AppSettings.defaults.fatGoal,
      restCalorieGoal:
          prefs.getDouble(_kRestCalories) ??
          AppSettings.defaults.restCalorieGoal,
      trainingDays: days.isEmpty ? AppSettings.defaults.trainingDays : days,
      deloadDismissedWeek: prefs.getString(_kDeloadDismissed) ?? '',
      language: prefs.getString(_kLanguage) ?? deviceLanguage(),
      visionModels: prefs.getString(_kVisionModels) ?? '',
      adaptiveEnabled:
          prefs.getBool(_kAdaptive) ?? AppSettings.defaults.adaptiveEnabled,
      goalMode: prefs.getString(_kGoalMode) ?? AppSettings.defaults.goalMode,
      goalPace: prefs.getString(_kGoalPace) ?? AppSettings.defaults.goalPace,
      checkInWeek: prefs.getString(_kCheckInWeek) ?? '',
      coachNote: prefs.getString(_kCoachNote) ?? '',
      coachNoteWeek: prefs.getString(_kCoachNoteWeek) ?? '',
      shift: ShiftSettings.decode(prefs.getString(_kShift)),
    );
  }

  Future<void> save(AppSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kApiKey,
      VisionService.normalizeKey(settings.geminiApiKey),
    );
    await prefs.setString(
      _kGroqKey,
      VisionService.normalizeKey(settings.groqApiKey),
    );
    await prefs.setDouble(_kCalories, settings.calorieGoal);
    await prefs.setDouble(_kProtein, settings.proteinGoal);
    await prefs.setDouble(_kCarbs, settings.carbsGoal);
    await prefs.setDouble(_kFat, settings.fatGoal);
    await prefs.setDouble(_kRestCalories, settings.restCalorieGoal);
    final days = settings.trainingDays.toList()..sort();
    await prefs.setString(_kTrainingDays, days.join(','));
    await prefs.setString(_kDeloadDismissed, settings.deloadDismissedWeek);
    await prefs.setString(_kCheckInWeek, settings.checkInWeek);
    await prefs.setString(_kCoachNote, settings.coachNote);
    await prefs.setString(_kCoachNoteWeek, settings.coachNoteWeek);
    await prefs.setString(_kLanguage, settings.language);
    await prefs.setString(_kVisionModels, settings.visionModels.trim());
    await prefs.setBool(_kAdaptive, settings.adaptiveEnabled);
    await prefs.setString(_kGoalMode, settings.goalMode);
    await prefs.setString(_kGoalPace, settings.goalPace);
    await prefs.setString(_kShift, settings.shift.encode());
  }
}
