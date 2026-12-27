import 'package:flutter_test/flutter_test.dart';
import 'package:sahha/data/meal_plan.dart';
import 'package:sahha/data/plan_foods.dart';
import 'package:sahha/data/shift.dart';

void main() {
  const settings = ShiftSettings.defaults;

  ShiftDef shift(String id) => settings.byId(id)!;

  DayTimeline day(
    String? shiftId, {
    DateTime? date,
    double kcal = 2200,
    ShiftSettings? withSettings,
  }) {
    final s = withSettings ?? settings;
    return buildDayTimeline(
      day: date ?? DateTime(2026, 12, 30),
      shift: shiftId == null ? null : s.byId(shiftId),
      settings: s,
      baseKcal: kcal,
    );
  }

  group('shift timeline', () {
    test('the three shipped shifts are defaults, not fixed times', () {
      expect(settings.shifts.map((s) => s.id), ['morning', 'evening', 'night']);
      expect(shift('morning').startMin, 8 * 60);
      expect(shift('night').endMin, 8 * 60);
    });

    test('morning shift: wake before the shift, sleep in the evening', () {
      final t = day('morning');
      expect(t.wake.hour, 6);
      expect(t.shiftStart!.hour, 8);
      expect(t.shiftEnd!.hour, 16);
      expect(t.sleep.hour, 23);
      expect(t.sleep.day, 30);
    });

    test('evening shift ends at midnight and sleeps after it', () {
      final t = day('evening');
      expect(t.wake.hour, 14);
      expect(t.shiftStart!.hour, 16);
      expect(t.shiftEnd!.hour, 0);
      expect(t.shiftEnd!.day, 31);
      expect(t.sleep.hour, 1);
      expect(t.sleep.day, 31);
    });

    test('night shift starts after midnight of the waking day', () {
      final t = day('night');
      expect(t.wake.day, 30);
      expect(t.wake.hour, 22);
      expect(t.shiftStart!.day, 31);
      expect(t.shiftStart!.hour, 0);
      expect(t.shiftEnd!.hour, 8);
      expect(t.sleep.hour, 9);
      expect(t.sleep.day, 31);
    });

    test('a day off has no shift and wakes on its own clock', () {
      final t = day(null);
      expect(t.shiftStart, isNull);
      expect(t.shiftEnd, isNull);
      expect(t.wake.hour, 8);
      expect(t.sleep.hour, 23);
    });

    test('the main meal always ends before the shift starts', () {
      for (final s in settings.shifts) {
        final t = day(s.id);
        final main = t.windowFor(MealSlot.main);
        expect(
          main.end.isAfter(t.shiftStart!),
          isFalse,
          reason: 'main meal must be before the shift on ${s.id}',
        );
        expect(main.end.isAfter(main.start), isTrue);
      }
    });

    test('the snack sits in the middle of the shift', () {
      for (final s in settings.shifts) {
        final t = day(s.id);
        final snack = t.windowFor(MealSlot.snack);
        final midShift = t.shiftStart!.add(
          Duration(minutes: t.shiftEnd!.difference(t.shiftStart!).inMinutes ~/ 2),
        );
        expect(
          snack.start.isBefore(midShift) && snack.end.isAfter(midShift),
          isTrue,
          reason: 'snack should straddle the middle of the ${s.id} shift',
        );
      }
    });

    test('the small meal comes after the shift and before sleep', () {
      for (final s in settings.shifts) {
        final t = day(s.id);
        final light = t.windowFor(MealSlot.light);
        expect(light.start.isBefore(t.shiftEnd!), isFalse);
        expect(light.end.isAfter(t.sleep), isFalse);
        expect(t.sleep.difference(light.end) >= smallMealGap, isTrue);
      }
    });

    test('nothing large is scheduled inside two hours of sleep', () {
      for (final id in [null, ...settings.shifts.map((s) => s.id)]) {
        final t = day(id);
        for (final slot in [MealSlot.main, MealSlot.snack]) {
          expect(
            t.windowFor(slot).end.isAfter(t.lastLargeMealEnd),
            isFalse,
            reason: '$slot ends inside the two hours before sleep on $id',
          );
        }
      }
    });

    test('caffeine stops six hours before sleep', () {
      for (final id in [null, ...settings.shifts.map((s) => s.id)]) {
        final t = day(id);
        expect(t.sleep.difference(t.caffeineCutoff), caffeineGap);
      }
    });

    test('a shift day plans above the app target, a day off does not', () {
      expect(day('morning').targetKcal, 2310);
      expect(day(null).targetKcal, 2200);
    });

    test('the shift energy adjustment can be switched off', () {
      const none = ShiftSettings(shiftEnergyPercent: 0);
      final t = buildDayTimeline(
        day: DateTime(2026, 12, 30),
        shift: shift('night'),
        settings: none,
        baseKcal: 2000,
      );
      expect(t.targetKcal, 2000);
    });
  });

  group('shifts he edits himself', () {
    test('a shift he adds drives the day exactly like a shipped one', () {
      const mine = ShiftDef(
        id: 'shift4',
        name: 'Late',
        startMin: 14 * 60,
        endMin: 22 * 60,
        wakeLeadMin: 150,
        sleepAfterEndMin: 120,
      );
      final custom = settings.copyWith(shifts: [...settings.shifts, mine]);
      final t = day('shift4', withSettings: custom);
      expect(t.shift!.name, 'Late');
      expect(t.wake.hour, 11);
      expect(t.wake.minute, 30);
      expect(t.shiftStart!.hour, 14);
      expect(t.shiftEnd!.hour, 22);
      expect(t.sleep.hour, 0);
      expect(t.windowFor(MealSlot.main).end.hour, 13);
      expect(t.windowFor(MealSlot.snack).start.hour, 17);
      expect(t.sleep.difference(t.windowFor(MealSlot.light).end),
          greaterThanOrEqualTo(smallMealGap));
    });

    test('retiming a shift moves every day that uses it', () {
      final later = settings.copyWith(
        shifts: [
          shift('morning').copyWith(startMin: 10 * 60, endMin: 18 * 60),
          shift('evening'),
          shift('night'),
        ],
      );
      final t = day('morning', withSettings: later);
      expect(t.shiftStart!.hour, 10);
      expect(t.wake.hour, 8);
      expect(t.windowFor(MealSlot.main).end.hour, 9);
    });

    test('renaming keeps the id, so the days that picked it stay picked', () {
      final renamed = settings.copyWith(
        shifts: [
          shift('morning').copyWith(name: 'صبحية'),
          shift('evening'),
          shift('night'),
        ],
      );
      final t = day('morning', withSettings: renamed);
      expect(t.shift!.id, 'morning');
      expect(t.shift!.name, 'صبحية');
      expect(t.shift!.hasOwnName, isTrue);
      expect(shift('morning').hasOwnName, isFalse);
    });

    test('deleting a shift leaves its days as days off, nothing else', () {
      final without = settings.copyWith(
        shifts: [shift('evening'), shift('night')],
      );
      final gone = day('morning', withSettings: without);
      expect(gone.shift, isNull);
      expect(gone.shiftStart, isNull);
      expect(gone.wake.hour, 8);
      expect(day('evening', withSettings: without).shiftStart!.hour, 16);
    });

    test('his shifts, their names and the off-day clock survive storage', () {
      final mine = settings.copyWith(
        shifts: [
          shift('morning').copyWith(name: 'Morning A', startMin: 7 * 60),
          shift('evening').copyWith(name: 'Evening B'),
          shift('night'),
          const ShiftDef(
            id: 'shift9',
            name: 'Half day',
            startMin: 9 * 60,
            endMin: 13 * 60,
            wakeLeadMin: 60,
            sleepAfterEndMin: 240,
          ),
        ],
        offWakeMin: 9 * 60 + 15,
        offSleepMin: 22 * 60 + 45,
        shiftEnergyPercent: 8,
      );
      final back = ShiftSettings.decode(mine.encode());
      expect(back.shifts.length, 4);
      expect(back.shifts[0].name, 'Morning A');
      expect(back.shifts[0].startMin, 7 * 60);
      expect(back.shifts[1].name, 'Evening B');
      expect(back.shifts[3].id, 'shift9');
      expect(back.shifts[3].name, 'Half day');
      expect(back.shifts[3].sleepAfterEndMin, 240);
      expect(back.offWakeMin, 9 * 60 + 15);
      expect(back.offSleepMin, 22 * 60 + 45);
      expect(back.shiftEnergyPercent, 8);
    });

    test('bad or missing storage falls back to the shipped shifts', () {
      expect(ShiftSettings.decode('not json').shifts.length, 3);
      expect(ShiftSettings.decode(null).shifts.length, 3);
      expect(ShiftSettings.decode('{"shifts":[]}').shifts.length, 3);
    });

    test('a new shift gets an id that does not collide', () {
      expect(ShiftSettings.newId({'morning', 'evening', 'night'}), 'shift4');
      expect(ShiftSettings.newId({'shift4'}), 'shift2');
      expect(ShiftSettings.newId({'shift2', 'shift3'}), 'shift4');
    });

    test('a shift that ends before it starts crosses midnight', () {
      const night = ShiftDef(id: 'x', startMin: 22 * 60, endMin: 6 * 60);
      expect(night.durationMin, 8 * 60);
    });
  });

  group('meal plan', () {
    DayMeals plan(
      String? shiftId, {
      double kcal = 2200,
      double protein = 160,
      Map<MealSlot, String> chosen = const {},
      ShiftSettings? withSettings,
    }) {
      final s = withSettings ?? settings;
      return buildDayMeals(
        timeline: day(shiftId, kcal: kcal, withSettings: s),
        foods: PlanFoods.all,
        options: PlanFoods.options,
        proteinGoal: protein,
        chosenOptionIds: chosen,
      );
    }

    test('every slot gets a meal inside the day target', () {
      final p = plan('morning');
      expect(p.slots.length, 3);
      for (final s in p.slots) {
        expect(s.meal.kcal, greaterThan(0));
        expect(s.meal.items, isNotEmpty);
        expect(s.window.start.isBefore(s.window.end), isTrue);
      }
      expect(p.plannedKcal, lessThanOrEqualTo(p.timeline.targetKcal));
      expect(p.freeKcal, greaterThan(0));
    });

    test('the plan follows the target when the target moves', () {
      final small = plan('morning', kcal: 1700);
      final big = plan('morning', kcal: 2600);
      expect(big.plannedKcal, greaterThan(small.plannedKcal));
      expect(big.plannedProtein, greaterThan(small.plannedProtein));
    });

    test('a shift he added plans against its own target', () {
      const mine = ShiftDef(id: 'shift5', name: 'Late', startMin: 15 * 60,
          endMin: 23 * 60);
      final custom = settings.copyWith(shifts: [...settings.shifts, mine]);
      final p = plan('shift5', withSettings: custom);
      expect(p.timeline.shift!.name, 'Late');
      expect(p.plannedKcal, greaterThan(0));
      for (final s in p.slots) {
        expect(s.meal.kcal, lessThanOrEqualTo(s.targetKcal * 1.35));
      }
    });

    test('the small meal stays small enough for before sleep', () {
      for (final id in [null, ...settings.shifts.map((s) => s.id)]) {
        final p = plan(id);
        final light = p.slotPlan(MealSlot.light)!;
        expect(light.meal.kcal, lessThanOrEqualTo(p.timeline.targetKcal * 0.33));
      }
    });

    test('alternatives are interchangeable: same slot, close kcal and protein',
        () {
      final p = plan('morning', kcal: 2300, protein: 165);
      var any = false;
      for (final s in p.slots) {
        for (final a in s.alternatives) {
          any = true;
          expect(a.slot, s.slot);
          expect(a.optionId, isNot(s.meal.optionId));
          expect(
            (a.kcal - s.meal.kcal).abs(),
            lessThanOrEqualTo(s.meal.kcal * alternativeKcalTolerance),
          );
          expect(
            (a.protein - s.meal.protein).abs(),
            lessThanOrEqualTo(alternativeProteinTolerance),
          );
        }
      }
      expect(any, isTrue);
    });

    test('a swap he picked wins, and only for that slot', () {
      final auto = plan('morning');
      final other = PlanFoods.options
          .where((o) =>
              o.slot == MealSlot.main && o.id != auto.slots.first.meal.optionId)
          .first;
      final swapped = plan('morning', chosen: {MealSlot.main: other.id});
      expect(swapped.slotPlan(MealSlot.main)!.meal.optionId, other.id);
      expect(
        swapped.slotPlan(MealSlot.snack)!.meal.optionId,
        auto.slotPlan(MealSlot.snack)!.meal.optionId,
      );
    });

    test('an unknown saved choice falls back to the automatic pick', () {
      final p = plan(null, chosen: {MealSlot.main: 'gone_option'});
      expect(p.slotPlan(MealSlot.main)!.meal.optionId, isNotEmpty);
    });

    test('every option has sourced numbers, and every slot has choices', () {
      for (final o in PlanFoods.options) {
        for (final i in o.items) {
          final f = PlanFoods.byId[i.foodId];
          expect(f, isNotNull, reason: 'missing food ${i.foodId}');
          expect(f!.source, contains('USDA'));
          expect(f.kcalPer100, greaterThan(0));
        }
      }
      for (final slot in MealSlotKey.order) {
        expect(PlanFoods.options.where((o) => o.slot == slot).length,
            greaterThanOrEqualTo(3));
      }
    });
  });
}
