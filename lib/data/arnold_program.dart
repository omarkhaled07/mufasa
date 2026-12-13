import 'models.dart';

/// Omar's own Arnold split: the 5-day Gymaweya program from the PDF he sent
/// (Day 1 chest+back, Day 2 shoulders+arms, Day 3 legs, Day 4 chest+back,
/// Day 5 shoulders+arms). Sets and reps are exactly as written in his PDF.
class ArnoldProgram {
  ArnoldProgram._();

  /// Names of the warmup movements, so upgrades can tell whether a routine
  /// already has its warmup block.
  static const List<String> warmupNames = [
    'Light cardio warmup',
    'Arm circles',
    'Leg swings',
    'Cat-cow stretch',
  ];

  /// Day 5 superset partners from his PDF (matched by English name).
  static const List<String> day5Superset = [
    'Cable lateral raise',
    'Dumbbell upright row',
  ];

  /// Exercises from his program that are not in the default library.
  static const List<Exercise> extraExercises = [
    Exercise(
      nameEn: 'Neutral lat pulldown',
      nameAr: 'سحب ظهر محايد',
      muscleGroup: 'ظهر',
      equipment: 'cable',
    ),
    Exercise(
      nameEn: 'Wide grip T-bar row',
      nameAr: 'سحب تي بار قبضة واسعة',
      muscleGroup: 'ظهر',
      equipment: 'barbell',
    ),
    Exercise(
      nameEn: 'High to low cable row',
      nameAr: 'سحب كابل من عالي لواطي',
      muscleGroup: 'ظهر',
      equipment: 'cable',
    ),
    Exercise(
      nameEn: 'Wide grip seated row',
      nameAr: 'سحب جالس قبضة واسعة',
      muscleGroup: 'ظهر',
      equipment: 'cable',
    ),
    Exercise(
      nameEn: 'Unilateral seated row',
      nameAr: 'سحب جالس ذراع واحدة',
      muscleGroup: 'ظهر',
      equipment: 'cable',
    ),
    Exercise(
      nameEn: 'Machine chest fly',
      nameAr: 'تفتيح صدر جهاز',
      muscleGroup: 'صدر',
      equipment: 'machine',
    ),
    Exercise(
      nameEn: 'Incline chest press machine',
      nameAr: 'ضغط صدر مائل جهاز',
      muscleGroup: 'صدر',
      equipment: 'machine',
    ),
    Exercise(
      nameEn: 'Cable lateral raise',
      nameAr: 'رفع جانبي كابل',
      muscleGroup: 'كتف',
      equipment: 'cable',
    ),
    Exercise(
      nameEn: 'Dumbbell upright row',
      nameAr: 'سحب عمودي دامبل',
      muscleGroup: 'كتف',
      equipment: 'dumbbell',
    ),
    Exercise(
      nameEn: 'Cable overhead tricep extension',
      nameAr: 'ترايسبس كابل فوق الرأس',
      muscleGroup: 'ترايسبس',
      equipment: 'cable',
    ),
    Exercise(
      nameEn: 'Rope triceps pushdown',
      nameAr: 'ترايسبس حبل',
      muscleGroup: 'ترايسبس',
      equipment: 'cable',
    ),
    Exercise(
      nameEn: 'Incline cable bicep curl',
      nameAr: 'بايسبس كابل مائل',
      muscleGroup: 'بايسبس',
      equipment: 'cable',
    ),
    Exercise(
      nameEn: 'Incline dumbbell bicep curl',
      nameAr: 'بايسبس دامبل مائل',
      muscleGroup: 'بايسبس',
      equipment: 'dumbbell',
    ),
    Exercise(
      nameEn: 'Cable preacher curl',
      nameAr: 'بايسبس بريتشر كابل',
      muscleGroup: 'بايسبس',
      equipment: 'cable',
    ),
    Exercise(
      nameEn: 'Standing leg curl',
      nameAr: 'ثني رجل واقف',
      muscleGroup: 'رجل',
      equipment: 'machine',
    ),
    Exercise(
      nameEn: 'Seated leg curl',
      nameAr: 'ثني رجل جالس',
      muscleGroup: 'رجل',
      equipment: 'machine',
    ),
    Exercise(
      nameEn: 'Hip adduction',
      nameAr: 'ضم الفخذ',
      muscleGroup: 'رجل',
      equipment: 'machine',
    ),
    Exercise(
      nameEn: 'Dead bug',
      nameAr: 'ديد باج',
      muscleGroup: 'بطن',
      equipment: 'bodyweight',
    ),
    // Warmup / mobility movements preloaded at the top of each Arnold day.
    Exercise(
      nameEn: 'Light cardio warmup',
      nameAr: 'إحماء كارديو خفيف',
      muscleGroup: 'كارديو',
      equipment: 'bodyweight',
    ),
    Exercise(
      nameEn: 'Arm circles',
      nameAr: 'دواير بالدراع',
      muscleGroup: 'جسم كامل',
      equipment: 'bodyweight',
    ),
    Exercise(
      nameEn: 'Leg swings',
      nameAr: 'تأرجح الرجل',
      muscleGroup: 'جسم كامل',
      equipment: 'bodyweight',
    ),
    Exercise(
      nameEn: 'Cat-cow stretch',
      nameAr: 'تمدد القطة والبقرة',
      muscleGroup: 'جسم كامل',
      equipment: 'bodyweight',
    ),
  ];

  static const List<SeedRoutine> routines = [
    SeedRoutine(
      nameEn: 'Arnold Day 1 - Chest & Back',
      nameAr: 'أرنولد يوم ١ - صدر وضهر',
      items: [
        SeedRoutineItem('Arm circles', 1, 10),
        SeedRoutineItem('Cat-cow stretch', 1, 10),
        SeedRoutineItem('Incline dumbbell press', 2, 12),
        SeedRoutineItem('Neutral lat pulldown', 2, 12),
        SeedRoutineItem('Machine chest press', 2, 12),
        SeedRoutineItem('Wide grip T-bar row', 2, 12),
        SeedRoutineItem('Machine chest fly', 2, 12),
        SeedRoutineItem('High to low cable row', 2, 12),
        SeedRoutineItem('Cable crunch', 2, 12),
        SeedRoutineItem('Dead bug', 2, 12),
      ],
    ),
    SeedRoutine(
      nameEn: 'Arnold Day 2 - Shoulders & Arms',
      nameAr: 'أرنولد يوم ٢ - كتف وذراع',
      items: [
        SeedRoutineItem('Arm circles', 1, 10),
        SeedRoutineItem('Light cardio warmup', 1, 10),
        SeedRoutineItem('Seated dumbbell shoulder press', 2, 12),
        SeedRoutineItem('Cable lateral raise', 2, 12),
        SeedRoutineItem('Rear delt fly', 2, 12),
        SeedRoutineItem('Cable overhead tricep extension', 2, 12),
        SeedRoutineItem('Incline cable bicep curl', 2, 12),
        SeedRoutineItem('Rope triceps pushdown', 2, 12),
        SeedRoutineItem('Dumbbell bicep curl', 2, 12),
        SeedRoutineItem('Hammer curl', 3, 12),
      ],
    ),
    SeedRoutine(
      nameEn: 'Arnold Day 3 - Legs',
      nameAr: 'أرنولد يوم ٣ - رجل',
      items: [
        SeedRoutineItem('Leg swings', 1, 10),
        SeedRoutineItem('Light cardio warmup', 1, 10),
        SeedRoutineItem('Leg press', 3, 12),
        SeedRoutineItem('Standing leg curl', 2, 12),
        SeedRoutineItem('Leg extension', 2, 12),
        SeedRoutineItem('Seated leg curl', 2, 12),
        SeedRoutineItem('Hip adduction', 2, 12),
        SeedRoutineItem('Standing calf raise', 2, 12),
        SeedRoutineItem('Plank', 2, 12),
        SeedRoutineItem('Glute bridge', 4, 12),
      ],
    ),
    SeedRoutine(
      nameEn: 'Arnold Day 4 - Chest & Back',
      nameAr: 'أرنولد يوم ٤ - صدر وضهر',
      items: [
        SeedRoutineItem('Arm circles', 1, 10),
        SeedRoutineItem('Cat-cow stretch', 1, 10),
        SeedRoutineItem('Incline chest press machine', 3, 12),
        SeedRoutineItem('Neutral lat pulldown', 2, 12),
        SeedRoutineItem('Machine chest press', 2, 12),
        SeedRoutineItem('Wide grip seated row', 4, 12),
        SeedRoutineItem('Machine chest fly', 4, 12),
        SeedRoutineItem('Unilateral seated row', 2, 12),
        SeedRoutineItem('Plank', 2, 12),
      ],
    ),
    SeedRoutine(
      nameEn: 'Arnold Day 5 - Shoulders & Arms',
      nameAr: 'أرنولد يوم ٥ - كتف وذراع',
      items: [
        SeedRoutineItem('Arm circles', 1, 10),
        SeedRoutineItem('Light cardio warmup', 1, 10),
        SeedRoutineItem('Seated dumbbell shoulder press', 3, 12),
        // His PDF programs these two as a superset.
        SeedRoutineItem('Cable lateral raise', 4, 12, supersetGroup: 1),
        SeedRoutineItem('Dumbbell upright row', 4, 12, supersetGroup: 1),
        SeedRoutineItem('Cable overhead tricep extension', 2, 12),
        SeedRoutineItem('Rear delt fly', 3, 12),
        SeedRoutineItem('Rope triceps pushdown', 2, 12),
        SeedRoutineItem('Incline dumbbell bicep curl', 2, 12),
        SeedRoutineItem('Cable preacher curl', 3, 12),
      ],
    ),
  ];
}

class SeedRoutine {
  const SeedRoutine({
    required this.nameEn,
    required this.nameAr,
    required this.items,
  });
  final String nameEn;
  final String nameAr;
  final List<SeedRoutineItem> items;
}

class SeedRoutineItem {
  const SeedRoutineItem(
    this.exerciseEn,
    this.sets,
    this.reps, {
    this.supersetGroup,
  });
  final String exerciseEn;
  final int sets;
  final int reps;
  final int? supersetGroup;
}
