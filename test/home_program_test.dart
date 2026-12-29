import 'package:flutter_test/flutter_test.dart';
import 'package:sahha/data/arnold_program.dart';
import 'package:sahha/data/home_program.dart';
import 'package:sahha/data/routine_seed.dart';
import 'package:sahha/data/seed_data.dart';
import 'package:sahha/l10n/app_strings.dart';

void main() {
  final library = {
    for (final e in [
      ...SeedData.defaultExercises,
      ...ArnoldProgram.extraExercises,
      ...HomeProgram.exercises,
    ])
      e.nameEn: e,
  };

  group('home exercises', () {
    test('every home movement is bodyweight', () {
      for (final e in HomeProgram.exercises) {
        expect(e.equipment, 'bodyweight', reason: e.nameEn);
      }
    });

    test('nothing in the home program needs gym equipment', () {
      final allowed = {
        ...HomeProgram.exercises.map((e) => e.nameEn),
        ...HomeProgram.existingHomeNames,
      };
      for (final session in HomeProgram.sessions) {
        for (final item in session.items) {
          expect(
            allowed.contains(item.exerciseEn),
            isTrue,
            reason: '${item.exerciseEn} is not a home movement',
          );
        }
      }
      // And the gym movements stay out of it.
      for (final banned in [
        'Barbell bench press',
        'Lat pulldown',
        'Leg press',
        'Cable crossover',
        'Dumbbell bicep curl',
        'Pull-up',
        'Hanging leg raise',
        'Dips',
      ]) {
        final used = HomeProgram.sessions
            .any((s) => s.items.any((i) => i.exerciseEn == banned));
        expect(used, isFalse, reason: '$banned needs equipment');
      }
    });

    test('every session movement exists in the library', () {
      for (final session in HomeProgram.sessions) {
        for (final item in session.items) {
          expect(library.containsKey(item.exerciseEn), isTrue,
              reason: 'missing ${item.exerciseEn} in ${session.nameEn}');
        }
      }
    });

    test('every home movement has both names and a muscle group', () {
      for (final e in HomeProgram.exercises) {
        expect(e.nameAr.trim(), isNotEmpty, reason: e.nameEn);
        expect(S.muscleKeys.contains(e.muscleGroup), isTrue,
            reason: '${e.nameEn} has muscle group ${e.muscleGroup}');
      }
    });

    test('the four sessions are shaped sensibly', () {
      expect(HomeProgram.sessions.length, 4);
      expect(HomeProgram.recoveryIndex, 3);
      for (final s in HomeProgram.sessions) {
        expect(s.items.length, greaterThanOrEqualTo(6), reason: s.nameEn);
        expect(s.nameAr.trim(), isNotEmpty);
        for (final i in s.items) {
          expect(i.sets, inInclusiveRange(1, 5));
          expect(i.reps, inInclusiveRange(8, 40));
        }
      }
      // A strength session carries real work, not one set of everything.
      final workingSets = HomeProgram.sessions
          .take(3)
          .expand((s) => s.items)
          .where((i) => i.sets >= 3)
          .length;
      expect(workingSets, greaterThanOrEqualTo(15));
    });

    test('the recovery session is lighter than the strength ones', () {
      int sets(SeedRoutine s) => s.items.fold(0, (sum, i) => sum + i.sets);
      final recovery = HomeProgram.sessions[HomeProgram.recoveryIndex];
      for (final i in HomeProgram.cycle) {
        expect(sets(HomeProgram.sessions[i]), greaterThan(sets(recovery)));
      }
    });

    test('byName finds a session and returns null for anything else', () {
      expect(HomeProgram.byName('Home B - Legs & glutes'), isNotNull);
      expect(HomeProgram.byName('Arnold Day 1 - Chest & Back'), isNull);
    });
  });

  group('seeding the routines', () {
    // The database resolves exercise names to ids; this is the same map.
    final names = library.keys.toList();
    final idByName = {
      for (var i = 0; i < names.length; i++) names[i]: i + 1,
    };

    test('every home routine seeds with all of its movements', () {
      for (final session in HomeProgram.sessions) {
        final seed = routineItemRows(session, idByName);
        expect(seed.missing, isEmpty, reason: '${session.nameEn} lost a name');
        expect(seed.rows.length, session.items.length,
            reason: '${session.nameEn} seeded ${seed.rows.length} of '
                '${session.items.length}');
        expect(seed.rows, isNotEmpty);
        for (final row in seed.rows) {
          expect(row['target_sets'] as int, greaterThan(0));
          expect(row['target_reps'] as int, greaterThan(0));
        }
      }
    });

    test('the gym program still seeds completely', () {
      for (final routine in ArnoldProgram.routines) {
        final seed = routineItemRows(routine, idByName);
        expect(seed.missing, isEmpty, reason: routine.nameEn);
        expect(seed.rows.length, routine.items.length);
      }
    });

    test('an unknown movement is reported instead of silently dropped', () {
      const broken = SeedRoutine(
        nameEn: 'Broken',
        nameAr: 'مكسور',
        items: [
          SeedRoutineItem('Push-up', 3, 10),
          SeedRoutineItem('Bench press on the moon', 3, 10),
        ],
      );
      final seed = routineItemRows(broken, idByName);
      expect(seed.isComplete, isFalse);
      expect(seed.missing, ['Bench press on the moon']);
      expect(seed.rows.length, 1);
    });
  });

  group('what to do today', () {
    HomeRecommendation rec({
      bool nightToday = false,
      bool nightYesterday = false,
      bool trainedToday = false,
      int last = -1,
      int days = 999,
    }) => recommendHomeSession(
      nightShiftToday: nightToday,
      nightShiftYesterday: nightYesterday,
      trainedToday: trainedToday,
      lastSessionIndex: last,
      daysSinceLast: days,
    );

    test('already trained today means nothing more', () {
      final r = rec(trainedToday: true, last: 0, days: 0);
      expect(r.sessionIndex, -1);
      expect(r.session, isNull);
      expect(r.reason, 'homeDoneToday');
    });

    test('a night shift today is mobility, never strength', () {
      final r = rec(nightToday: true, last: 0, days: 1);
      expect(r.sessionIndex, HomeProgram.recoveryIndex);
      expect(r.reason, 'homeNightShift');
    });

    test('the day after a night shift is mobility too', () {
      final r = rec(nightYesterday: true, last: 0, days: 1);
      expect(r.sessionIndex, HomeProgram.recoveryIndex);
      expect(r.reason, 'homeAfterNight');
    });

    test('otherwise the rotation moves A, B, C, A', () {
      expect(rec().sessionIndex, 0);
      expect(rec(last: 0, days: 1).sessionIndex, 1);
      expect(rec(last: 1, days: 2).sessionIndex, 2);
      expect(rec(last: 2, days: 1).sessionIndex, 0);
      expect(rec(last: 0, days: 1).reason, 'homeNext');
    });

    test('a recovery session does not advance the rotation', () {
      final r = rec(last: HomeProgram.recoveryIndex, days: 1);
      expect(r.sessionIndex, 0);
    });

    test('coming back after a break is flagged', () {
      expect(rec(last: 1, days: 6).reason, 'homeBackAfterBreak');
      expect(rec(last: 1, days: 6).sessionIndex, 2);
    });

    test('the reason always maps to a string that exists', () {
      for (final reason in [
        'homeDoneToday',
        'homeNightShift',
        'homeAfterNight',
        'homeNext',
        'homeBackAfterBreak',
      ]) {
        expect(S.t(reason), isNot(reason), reason: '$reason is missing');
      }
    });
  });
}
