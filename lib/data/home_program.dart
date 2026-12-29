/// Home training: movements he can do in a small flat with nothing but the
/// floor, a wall, a chair or the sofa, and a four-session program that survives
/// a rotating shift week.
///
/// Nothing here needs a bar, a band, a dumbbell, a bench or a doorframe. Where
/// a gym movement would normally need equipment, the program uses the
/// regression instead: the chair for the incline push-up, the floor for the
/// rows (prone Y-T-W and reverse snow angels in place of a cable or dumbbell
/// row), the sofa edge for the dip, the stairs for the calf raise.
///
/// The sessions are seeded as ordinary routines, so logging, history, volume
/// and progression work exactly as they do for the gym program. The only new
/// thing is which session to do today, which is worked out from his shift.
library;

import 'arnold_program.dart';
import 'models.dart';

class HomeProgram {
  HomeProgram._();

  /// Household movements that are not in the library yet. Everything is
  /// bodyweight: no bar, no dumbbell, no machine.
  static const List<Exercise> exercises = [
    Exercise(
      nameEn: 'Incline push-up (chair)',
      nameAr: 'ضغط مائل على كرسي',
      muscleGroup: 'صدر',
      equipment: 'bodyweight',
    ),
    Exercise(
      nameEn: 'Knee push-up',
      nameAr: 'ضغط على الركب',
      muscleGroup: 'صدر',
      equipment: 'bodyweight',
    ),
    Exercise(
      nameEn: 'Chair dip',
      nameAr: 'غطس على كرسي',
      muscleGroup: 'ترايسبس',
      equipment: 'bodyweight',
    ),
    Exercise(
      nameEn: 'Pike push-up',
      nameAr: 'ضغط بايك (كتف)',
      muscleGroup: 'كتف',
      equipment: 'bodyweight',
    ),
    Exercise(
      nameEn: 'Prone Y-T-W raise',
      nameAr: 'رفع Y-T-W على الأرض',
      muscleGroup: 'ظهر',
      equipment: 'bodyweight',
    ),
    Exercise(
      nameEn: 'Reverse snow angel',
      nameAr: 'ملاك الثلج العكسي',
      muscleGroup: 'ظهر',
      equipment: 'bodyweight',
    ),
    Exercise(
      nameEn: 'Superman hold',
      nameAr: 'سوبرمان ثابت',
      muscleGroup: 'ظهر',
      equipment: 'bodyweight',
    ),
    Exercise(
      nameEn: 'Chair squat',
      nameAr: 'سكوات على كرسي',
      muscleGroup: 'رجل',
      equipment: 'bodyweight',
    ),
    Exercise(
      nameEn: 'Reverse lunge',
      nameAr: 'اندفاع للخلف',
      muscleGroup: 'رجل',
      equipment: 'bodyweight',
    ),
    Exercise(
      nameEn: 'Wall sit',
      nameAr: 'قعدة على الحيطة',
      muscleGroup: 'رجل',
      equipment: 'bodyweight',
    ),
    Exercise(
      nameEn: 'Single-leg glute bridge',
      nameAr: 'كوبري أرداف برجل واحدة',
      muscleGroup: 'أرداف',
      equipment: 'bodyweight',
    ),
    Exercise(
      nameEn: 'Calf raise (stairs or floor)',
      nameAr: 'سمانة (على سلم أو الأرض)',
      muscleGroup: 'سمانة',
      equipment: 'bodyweight',
    ),
    Exercise(
      nameEn: 'Side plank',
      nameAr: 'بلانك جانبي',
      muscleGroup: 'بطن',
      equipment: 'bodyweight',
    ),
    Exercise(
      nameEn: 'Hollow hold',
      nameAr: 'هولو ثابت',
      muscleGroup: 'بطن',
      equipment: 'bodyweight',
    ),
    Exercise(
      nameEn: 'Bird dog',
      nameAr: 'بيرد دوج',
      muscleGroup: 'بطن',
      equipment: 'bodyweight',
    ),
    Exercise(
      nameEn: 'Mountain climber',
      nameAr: 'متسلق الجبل',
      muscleGroup: 'كارديو',
      equipment: 'bodyweight',
    ),
    Exercise(
      nameEn: 'Bear crawl',
      nameAr: 'زحف الدب',
      muscleGroup: 'جسم كامل',
      equipment: 'bodyweight',
    ),
    Exercise(
      nameEn: 'Jumping jack',
      nameAr: 'نط فتح وقفل',
      muscleGroup: 'كارديو',
      equipment: 'bodyweight',
    ),
  ];

  /// Bodyweight movements that were already in the library but were stored
  /// without an equipment value. The migration marks them so home mode and the
  /// library filter pick them up.
  static const List<String> existingHomeNames = [
    'Push-up',
    'Crunch',
    'Plank',
    'Dead bug',
    'Glute bridge',
    'Bulgarian split squat',
    'Walking lunge',
    'Hip thrust',
    'Burpees',
    'Arm circles',
    'Cat-cow stretch',
    'Leg swings',
    'Light cardio warmup',
  ];

  /// Four sessions. A, B and C are the strength cycle; D is the short mobility
  /// session for a night shift or the day after one.
  static const List<SeedRoutine> sessions = [
    SeedRoutine(
      nameEn: 'Home A - Push & core',
      nameAr: 'البيت أ - دفع وبطن',
      items: [
        SeedRoutineItem('Arm circles', 1, 10),
        SeedRoutineItem('Incline push-up (chair)', 4, 10),
        SeedRoutineItem('Knee push-up', 3, 12),
        SeedRoutineItem('Chair dip', 3, 10),
        SeedRoutineItem('Pike push-up', 3, 8),
        SeedRoutineItem('Plank', 3, 30),
        SeedRoutineItem('Hollow hold', 3, 20),
        SeedRoutineItem('Dead bug', 3, 12),
      ],
    ),
    SeedRoutine(
      nameEn: 'Home B - Legs & glutes',
      nameAr: 'البيت ب - رجل وأرداف',
      items: [
        SeedRoutineItem('Leg swings', 1, 10),
        SeedRoutineItem('Chair squat', 4, 12),
        SeedRoutineItem('Bulgarian split squat', 3, 10),
        SeedRoutineItem('Reverse lunge', 3, 12),
        SeedRoutineItem('Single-leg glute bridge', 3, 10),
        SeedRoutineItem('Wall sit', 3, 30),
        SeedRoutineItem('Calf raise (stairs or floor)', 3, 15),
        SeedRoutineItem('Crunch', 3, 15),
      ],
    ),
    SeedRoutine(
      nameEn: 'Home C - Pull & posture',
      nameAr: 'البيت ج - سحب وظهر',
      items: [
        SeedRoutineItem('Cat-cow stretch', 1, 10),
        SeedRoutineItem('Prone Y-T-W raise', 4, 12),
        SeedRoutineItem('Reverse snow angel', 3, 12),
        SeedRoutineItem('Superman hold', 3, 15),
        SeedRoutineItem('Bird dog', 3, 10),
        SeedRoutineItem('Side plank', 2, 20),
        SeedRoutineItem('Mountain climber', 3, 20),
      ],
    ),
    SeedRoutine(
      nameEn: 'Home D - Mobility & recovery',
      nameAr: 'البيت د - حركة واستشفاء',
      items: [
        SeedRoutineItem('Cat-cow stretch', 1, 10),
        SeedRoutineItem('Arm circles', 1, 10),
        SeedRoutineItem('Leg swings', 1, 10),
        SeedRoutineItem('Glute bridge', 2, 12),
        SeedRoutineItem('Bird dog', 2, 10),
        SeedRoutineItem('Dead bug', 2, 10),
        SeedRoutineItem('Side plank', 2, 20),
      ],
    ),
  ];

  /// Index of the mobility session, the one that fits a night shift.
  static const int recoveryIndex = 3;

  /// Index of the strength sessions in the order they rotate.
  static const List<int> cycle = [0, 1, 2];

  static SeedRoutine? byName(String name) {
    for (final s in sessions) {
      if (s.nameEn == name) return s;
    }
    return null;
  }
}

/// What to do today, and why.
class HomeRecommendation {
  const HomeRecommendation({required this.sessionIndex, required this.reason});

  /// Index into [HomeProgram.sessions], or -1 for a rest day.
  final int sessionIndex;

  /// Localisation key for the line shown under the session name.
  final String reason;

  SeedRoutine? get session => sessionIndex >= 0
      ? HomeProgram.sessions[sessionIndex]
      : null;
}

/// Picks today's session from his shift and what he has already done.
///
/// The rule, in order:
/// 1. Trained already today: nothing more.
/// 2. A night shift today: the mobility session, because a strength session
///    plus a night shift is how a week falls apart.
/// 3. The day after a night shift: mobility again, for the same reason.
/// 4. Otherwise the next strength session in the A, B, C rotation, so a
///    rotating week never needs a fixed weekday.
HomeRecommendation recommendHomeSession({
  required bool nightShiftToday,
  required bool nightShiftYesterday,
  required bool trainedToday,
  required int lastSessionIndex,
  required int daysSinceLast,
}) {
  if (trainedToday) {
    return const HomeRecommendation(
      sessionIndex: -1,
      reason: 'homeDoneToday',
    );
  }
  if (nightShiftToday) {
    return const HomeRecommendation(
      sessionIndex: HomeProgram.recoveryIndex,
      reason: 'homeNightShift',
    );
  }
  if (nightShiftYesterday) {
    return const HomeRecommendation(
      sessionIndex: HomeProgram.recoveryIndex,
      reason: 'homeAfterNight',
    );
  }
  // Next in the strength cycle. A recovery session does not advance it.
  int next;
  if (lastSessionIndex < 0 || lastSessionIndex == HomeProgram.recoveryIndex) {
    next = HomeProgram.cycle.first;
  } else {
    final at = HomeProgram.cycle.indexOf(lastSessionIndex);
    next = HomeProgram.cycle[(at < 0 ? 0 : at + 1) % HomeProgram.cycle.length];
  }
  return HomeRecommendation(
    sessionIndex: next,
    reason: daysSinceLast >= 5 ? 'homeBackAfterBreak' : 'homeNext',
  );
}
