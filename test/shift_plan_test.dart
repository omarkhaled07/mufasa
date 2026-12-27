import 'package:flutter_test/flutter_test.dart';
import 'package:sahha/data/meal_plan.dart';
import 'package:sahha/data/plan_foods.dart';
import 'package:sahha/data/shift.dart';

void main() {
  const settings = ShiftSettings.defaults;

  DayTimeline day(ShiftType shift, {DateTime? date, double kcal = 2200}) =>
      buildDayTimeline(
        day: date ?? DateTime(2026, 12, 30),
        shift: shift,
        settings: settings,
        baseKcal: kcal,
      );

  group('shift timeline', () {
    test('morning shift: wake before the shift, sleep in the evening', () {
      final t = day(ShiftType.morning);
      expect(t.wake.hour, 6);
      expect(t.shiftStart!.hour, 8);
      expect(t.shiftEnd!.hour, 16);
      expect(t.sleep.hour, 23);
      expect(t.sleep.day, 30);
    });

    test('evening shift ends at midnight and sleeps after it', () {
      final t = day(ShiftType.evening);
      expect(t.wake.hour, 14);
      expect(t.shiftStart!.hour, 16);
      expect(t.shiftEnd!.hour, 0);
      expect(t.shiftEnd!.day, 31);
      expect(t.sleep.hour, 1);
      expect(t.sleep.day, 31);
    });

    test('night shift starts after midnight of the waking day', () {
      final t = day(ShiftType.night);
      expect(t.wake.day, 30);
      expect(t.wake.hour, 22);
      expect(t.shiftStart!.day, 31);
      expect(t.shiftStart!.hour, 0);
      expect(t.shiftEnd!.hour, 8);
      expect(t.sleep.hour, 9);
      expect(t.sleep.day, 31);
    });

    test('a day off has no shift and wakes on its own clock', () {
      final t = day(ShiftType.off);
      expect(t.shiftStart, isNull);
      expect(t.shiftEnd, isNull);
      expect(t.wake.hour, 8);
      expect(t.sleep.hour, 23);
    });

    test('the main meal always ends before the shift starts', () {
      for (final s in ShiftTypeKey.working) {
        final t = day(s);
        final main = t.windowFor(MealSlot.main);
        expect(
          main.end.isAfter(t.shiftStart!),
          isFalse,
          reason: 'main meal must be before the shift on $s',
        );
        expect(main.end.isAfter(main.start), isTrue);
      }
    });

    test('the snack sits in the middle of the shift', () {
      for (final s in ShiftTypeKey.working) {
        final t = day(s);
        final snack = t.windowFor(MealSlot.snack);
        expect(snack.start.isBefore(t.shiftEnd!), isTrue);
        expect(snack.end.isAfter(t.shiftStart!), isTrue);
        final midShift = t.shiftStart!.add(
          Duration(minutes: t.shiftEnd!.difference(t.shiftStart!).inMinutes ~/ 2),
        );
        expect(
          snack.start.isBefore(midShift) && snack.end.isAfter(midShift),
          isTrue,
          reason: 'snack should straddle the middle of the $s shift',
        );
      }
    });

    test('the small meal comes after the shift and before sleep', () {
      for (final s in ShiftTypeKey.working) {
        final t = day(s);
        final light = t.windowFor(MealSlot.light);
        expect(light.start.isBefore(t.shiftEnd!), isFalse);
        expect(light.end.isAfter(t.sleep), isFalse);
        expect(
          t.sleep.difference(light.end) >= smallMealGap,
          isTrue,
          reason: 'the small meal must finish an hour before sleep',
        );
      }
    });

    test('nothing large is scheduled inside two hours of sleep', () {
      for (final s in ShiftType.values) {
        final t = day(s);
        for (final slot in [MealSlot.main, MealSlot.snack]) {
          final w = t.windowFor(slot);
          expect(
            w.end.isAfter(t.lastLargeMealEnd),
            isFalse,
            reason: '$slot ends inside the two hours before sleep on $s',
          );
        }
      }
    });

    test('caffeine stops six hours before sleep', () {
      for (final s in ShiftType.values) {
        final t = day(s);
        expect(t.sleep.difference(t.caffeineCutoff), caffeineGap);
      }
    });

    test('a shift day plans above the app target, a day off does not', () {
      final work = day(ShiftType.morning, kcal: 2200);
      final off = day(ShiftType.off, kcal: 2200);
      expect(work.baseKcal, 2200);
      expect(work.targetKcal, 2310);
      expect(off.targetKcal, 2200);
    });

    test('the shift energy adjustment can be switched off', () {
      const none = ShiftSettings(shiftEnergyPercent: 0);
      final t = buildDayTimeline(
        day: DateTime(2026, 12, 30),
        shift: ShiftType.night,
        settings: none,
        baseKcal: 2000,
      );
      expect(t.targetKcal, 2000);
    });

    test('custom shift times move the whole day', () {
      const custom = ShiftSettings(
        evening: ShiftTemplate(
          startMin: 14 * 60,
          endMin: 22 * 60,
          wakeLeadMin: 150,
          sleepAfterEndMin: 120,
        ),
      );
      final t = buildDayTimeline(
        day: DateTime(2026, 12, 30),
        shift: ShiftType.evening,
        settings: custom,
        baseKcal: 2000,
      );
      expect(t.wake.hour, 11);
      expect(t.wake.minute, 30);
      expect(t.shiftStart!.hour, 14);
      expect(t.sleep.hour, 0);
      expect(t.windowFor(MealSlot.main).end.hour, 13);
    });

    test('settings survive a round trip through storage', () {
      const custom = ShiftSettings(
        offWakeMin: 9 * 60 + 15,
        offSleepMin: 22 * 60 + 45,
        shiftEnergyPercent: 8,
      );
      final back = ShiftSettings.decode(custom.encode());
      expect(back.offWakeMin, 9 * 60 + 15);
      expect(back.offSleepMin, 22 * 60 + 45);
      expect(back.shiftEnergyPercent, 8);
      expect(back.morning.startMin, ShiftSettings.defaults.morning.startMin);
      expect(ShiftSettings.decode('not json').shiftEnergyPercent,
          ShiftSettings.defaults.shiftEnergyPercent);
    });
  });

  group('meal plan', () {
    DayMeals plan(ShiftType shift, {double kcal = 2200, double protein = 160,
        Map<MealSlot, String> chosen = const {}}) {
      final timeline = day(shift, kcal: kcal);
      return buildDayMeals(
        timeline: timeline,
        foods: PlanFoods.all,
        options: PlanFoods.options,
        proteinGoal: protein,
        chosenOptionIds: chosen,
      );
    }

    test('every slot gets a meal inside the day target', () {
      final p = plan(ShiftType.morning);
      expect(p.slots.length, 3);
      for (final s in p.slots) {
        expect(s.meal.kcal, greaterThan(0));
        expect(s.meal.items, isNotEmpty);
        expect(s.window.start.isBefore(s.window.end), isTrue);
      }
      // The plan leaves room for whatever he adds, without blowing the target.
      expect(p.plannedKcal, lessThanOrEqualTo(p.timeline.targetKcal));
      expect(p.freeKcal, greaterThan(0));
    });

    test('the plan follows the target when the target moves', () {
      final small = plan(ShiftType.morning, kcal: 1700);
      final big = plan(ShiftType.morning, kcal: 2600);
      expect(big.plannedKcal, greaterThan(small.plannedKcal));
      expect(big.plannedProtein, greaterThan(small.plannedProtein));
    });

    test('a night shift plans the same food against its own target', () {
      final night = plan(ShiftType.night);
      final off = plan(ShiftType.off);
      expect(night.timeline.targetKcal, greaterThan(off.timeline.targetKcal));
      expect(night.plannedKcal, greaterThan(0));
      for (final s in night.slots) {
        expect(
          s.meal.kcal,
          lessThanOrEqualTo(s.targetKcal * 1.35),
          reason: '${s.slot} is far off its share',
        );
      }
    });

    test('the small meal stays small enough for before sleep', () {
      for (final s in ShiftType.values) {
        final p = plan(s);
        final light = p.slotPlan(MealSlot.light)!;
        expect(light.meal.kcal, lessThanOrEqualTo(p.timeline.targetKcal * 0.33));
      }
    });

    test('alternatives are interchangeable: same slot, close kcal and protein',
        () {
      final p = plan(ShiftType.morning, kcal: 2300, protein: 165);
      var anyAlternatives = false;
      for (final s in p.slots) {
        for (final a in s.alternatives) {
          anyAlternatives = true;
          expect(a.slot, s.slot);
          expect(a.optionId, isNot(s.meal.optionId));
          expect(
            (a.kcal - s.meal.kcal).abs(),
            lessThanOrEqualTo(s.meal.kcal * alternativeKcalTolerance),
            reason: '${a.optionId} is not calorie-close to ${s.meal.optionId}',
          );
          expect(
            (a.protein - s.meal.protein).abs(),
            lessThanOrEqualTo(alternativeProteinTolerance),
            reason: '${a.optionId} is not protein-close',
          );
        }
      }
      expect(anyAlternatives, isTrue);
    });

    test('a swap he picked wins, and only for that slot', () {
      final auto = plan(ShiftType.morning);
      final other = PlanFoods.options
          .where((o) => o.slot == MealSlot.main && o.id != auto.slots.first.meal.optionId)
          .first;
      final swapped = plan(
        ShiftType.morning,
        chosen: {MealSlot.main: other.id},
      );
      expect(swapped.slotPlan(MealSlot.main)!.meal.optionId, other.id);
      expect(
        swapped.slotPlan(MealSlot.snack)!.meal.optionId,
        auto.slotPlan(MealSlot.snack)!.meal.optionId,
      );
      expect(
        swapped.slotPlan(MealSlot.light)!.meal.optionId,
        auto.slotPlan(MealSlot.light)!.meal.optionId,
      );
    });

    test('an unknown saved choice falls back to the automatic pick', () {
      final p = plan(ShiftType.off, chosen: {MealSlot.main: 'gone_option'});
      expect(p.slotPlan(MealSlot.main)!.meal.optionId, isNotEmpty);
    });

    test('every option in the library has sourced numbers for every food', () {
      for (final o in PlanFoods.options) {
        for (final i in o.items) {
          final f = PlanFoods.byId[i.foodId];
          expect(f, isNotNull, reason: 'missing food ${i.foodId}');
          expect(f!.source, contains('USDA'));
          expect(f.kcalPer100, greaterThan(0));
        }
      }
      // Both slots keep more than one choice, or "alternatives" would be a lie.
      for (final slot in MealSlotKey.order) {
        final count = PlanFoods.options.where((o) => o.slot == slot).length;
        expect(count, greaterThanOrEqualTo(3), reason: '$slot has too few');
      }
    });
  });
}
