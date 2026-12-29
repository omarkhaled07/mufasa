import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

/// Guide for one exercise (muscles, how-to text and photos), bundled offline
/// from free-exercise-db (Unlicense / public domain).
class ExerciseInfo {
  const ExerciseInfo({
    required this.id,
    required this.primary,
    required this.secondary,
    required this.level,
    required this.instructions,
    required this.images,
    this.instructionsAr = const [],
  });

  final String id;
  final List<String> primary;
  final List<String> secondary;
  final String level;
  final List<String> instructions;

  /// Arabic steps when the guide ships them (the home movements do). Empty
  /// means the Arabic UI falls back to the English steps.
  final List<String> instructionsAr;
  final int images;

  /// True when the Arabic UI is showing English steps, so the page can say so.
  bool get stepsAreEnglish => instructionsAr.isEmpty;

  /// The steps to show in the current language.
  List<String> stepsFor(bool arabic) =>
      arabic && instructionsAr.isNotEmpty ? instructionsAr : instructions;

  List<String> get imagePaths => [
    for (var i = 0; i < images; i++) 'assets/exercise_media/${id}_$i.jpg',
  ];

  factory ExerciseInfo.fromJson(Map<String, dynamic> j) => ExerciseInfo(
    id: j['id'] as String,
    primary: List<String>.from(j['primary'] as List),
    secondary: List<String>.from(j['secondary'] as List),
    level: (j['level'] as String?) ?? '',
    instructions: List<String>.from(j['instructions'] as List),
    instructionsAr: j['instructions_ar'] is List
        ? List<String>.from(j['instructions_ar'] as List)
        : const [],
    images: (j['images'] as num).toInt(),
  );
}

class ExerciseGuide {
  ExerciseGuide._();

  static Map<String, ExerciseInfo>? _cache;

  static Future<Map<String, ExerciseInfo>> _load() async {
    final cached = _cache;
    if (cached != null) return cached;
    final raw = await rootBundle.loadString('assets/exercise_db.json');
    final json = jsonDecode(raw) as Map<String, dynamic>;
    return _cache = {
      for (final e in json.entries)
        e.key: ExerciseInfo.fromJson(e.value as Map<String, dynamic>),
    };
  }

  /// Guide for an exercise by its English name, or null when there is none
  /// (custom exercises, warmups).
  static Future<ExerciseInfo?> forName(String nameEn) async =>
      (await _load())[nameEn];

  static const Map<String, String> _muscleAr = {
    'abdominals': 'بطن',
    'abductors': 'مبعدات الفخذ',
    'adductors': 'مقربات الفخذ',
    'biceps': 'بايسبس',
    'calves': 'سمانة',
    'chest': 'صدر',
    'forearms': 'سواعد',
    'glutes': 'أرداف',
    'hamstrings': 'خلفي الفخذ',
    'lats': 'جناح الظهر',
    'lower back': 'أسفل الظهر',
    'middle back': 'منتصف الظهر',
    'neck': 'رقبة',
    'quadriceps': 'أمامي الفخذ',
    'shoulders': 'كتف',
    'traps': 'ترابيس',
    'triceps': 'ترايسبس',
  };

  static String muscle(String key, {required bool ar}) {
    if (ar) return _muscleAr[key] ?? key;
    return key.isEmpty ? key : key[0].toUpperCase() + key.substring(1);
  }
}
