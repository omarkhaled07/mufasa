/// The day's meals: picks from a food library so the plan fits the calorie and
/// protein target the app computed, with interchangeable alternatives per slot.
///
/// Pure on purpose: no database, no clock, so the numbers can be tested.
library;

import 'shift.dart';

/// One food in the plan library, with its nutrition per 100 g from a named
/// source (never an estimate made up here).
class PlanFood {
  const PlanFood({
    required this.id,
    required this.nameEn,
    required this.nameAr,
    required this.kcalPer100,
    required this.proteinPer100,
    required this.carbsPer100,
    required this.fatPer100,
    required this.source,
  });

  final String id;
  final String nameEn;
  final String nameAr;
  final double kcalPer100;
  final double proteinPer100;
  final double carbsPer100;
  final double fatPer100;

  /// Where the numbers come from, e.g. 'USDA FDC 172688'.
  final String source;

  String name(bool arabic) => arabic ? nameAr : nameEn;
}

/// A food and how much of it, in grams.
class PlanItem {
  const PlanItem(this.foodId, this.grams);

  final String foodId;
  final double grams;
}

/// One meal the library offers for a slot, with its base portions (the way he
/// logged it). The builder scales it to the day's target.
class MealOption {
  const MealOption({
    required this.id,
    required this.slot,
    required this.items,
  });

  final String id;
  final MealSlot slot;
  final List<PlanItem> items;
}

/// A meal with its portions already scaled to the day.
class PlannedMeal {
  const PlannedMeal({
    required this.optionId,
    required this.slot,
    required this.items,
    required this.kcal,
    required this.protein,
    required this.carbs,
    required this.fat,
  });

  final String optionId;
  final MealSlot slot;
  final List<PlanItem> items;
  final double kcal;
  final double protein;
  final double carbs;
  final double fat;
}

/// One slot of the day: its window, the meal picked, and the swaps that fit
/// the same slot.
class SlotPlan {
  const SlotPlan({
    required this.slot,
    required this.window,
    required this.meal,
    required this.alternatives,
    required this.targetKcal,
    required this.targetProtein,
  });

  final MealSlot slot;
  final MealWindow window;
  final PlannedMeal meal;
  final List<PlannedMeal> alternatives;
  final double targetKcal;
  final double targetProtein;

  bool get hasAlternatives => alternatives.isNotEmpty;
}

/// A whole day of planned meals against a target.
class DayMeals {
  const DayMeals({
    required this.timeline,
    required this.slots,
    required this.plannedKcal,
    required this.plannedProtein,
    required this.plannedCarbs,
    required this.plannedFat,
  });

  final DayTimeline timeline;
  final List<SlotPlan> slots;
  final double plannedKcal;
  final double plannedProtein;
  final double plannedCarbs;
  final double plannedFat;

  SlotPlan? slotPlan(MealSlot slot) {
    for (final s in slots) {
      if (s.slot == slot) return s;
    }
    return null;
  }

  /// Calories the plan leaves for whatever he adds on the day.
  double get freeKcal => timeline.targetKcal - plannedKcal;
}

/// How the day's calories are split across the three slots. The rest (about a
/// fifth) is left free, so the plan does not eat the whole target.
const Map<MealSlot, double> slotKcalShare = {
  MealSlot.main: 0.40,
  MealSlot.snack: 0.13,
  MealSlot.light: 0.27,
};

/// Protein split. The snack carries a bigger share than its calories, because
/// it is the protein hit in the middle of a shift.
const Map<MealSlot, double> slotProteinShare = {
  MealSlot.main: 0.40,
  MealSlot.snack: 0.22,
  MealSlot.light: 0.28,
};

/// A swap counts as interchangeable only inside these bands.
const double alternativeKcalTolerance = 0.10;
const double alternativeProteinTolerance = 12;

/// Scale limits, so a portion never turns into something nobody would eat.
const double minScale = 0.45;
const double maxScale = 2.1;

double _kcalOf(List<PlanItem> items, Map<String, PlanFood> foods) =>
    items.fold(0.0, (sum, i) => sum + _food(foods, i).kcalPer100 * i.grams / 100);

PlanFood _food(Map<String, PlanFood> foods, PlanItem i) {
  final f = foods[i.foodId];
  if (f == null) {
    throw ArgumentError('unknown food ${i.foodId}');
  }
  return f;
}

({double kcal, double protein, double carbs, double fat}) _totals(
  List<PlanItem> items,
  Map<String, PlanFood> foods,
) {
  var kcal = 0.0, protein = 0.0, carbs = 0.0, fat = 0.0;
  for (final i in items) {
    final f = _food(foods, i);
    final g = i.grams / 100;
    kcal += f.kcalPer100 * g;
    protein += f.proteinPer100 * g;
    carbs += f.carbsPer100 * g;
    fat += f.fatPer100 * g;
  }
  return (kcal: kcal, protein: protein, carbs: carbs, fat: fat);
}

double _round5(double g) => (g / 5).round() * 5.0;

/// Scales a library option so its calories land on [targetKcal], then rounds
/// each portion to 5 g.
PlannedMeal _scale(
  MealOption option,
  double targetKcal,
  Map<String, PlanFood> foods,
) {
  final base = _kcalOf(option.items, foods);
  var k = base <= 0 ? 1.0 : targetKcal / base;
  if (k < minScale) k = minScale;
  if (k > maxScale) k = maxScale;
  final items = <PlanItem>[];
  for (final i in option.items) {
    final g = _round5(i.grams * k);
    if (g >= 5) items.add(PlanItem(i.foodId, g));
  }
  final t = _totals(items, foods);
  return PlannedMeal(
    optionId: option.id,
    slot: option.slot,
    items: items,
    kcal: t.kcal,
    protein: t.protein,
    carbs: t.carbs,
    fat: t.fat,
  );
}

/// Builds the day: one meal per slot, chosen to fit the slot's share of the
/// calorie and protein targets, plus the swaps that are close enough to trade
/// without moving the day.
///
/// [chosenOptionIds] holds the swaps he already picked for this date, so his
/// choice wins over the automatic pick.
DayMeals buildDayMeals({
  required DayTimeline timeline,
  required List<PlanFood> foods,
  required List<MealOption> options,
  required double proteinGoal,
  Map<MealSlot, String> chosenOptionIds = const {},
}) {
  final byId = {for (final f in foods) f.id: f};
  final slots = <SlotPlan>[];
  var kcal = 0.0, protein = 0.0, carbs = 0.0, fat = 0.0;

  for (final slot in MealSlotKey.order) {
    final candidates = options.where((o) => o.slot == slot).toList();
    if (candidates.isEmpty) continue;

    final window = timeline.windowFor(slot);
    final slotKcal = timeline.targetKcal * (slotKcalShare[slot] ?? 0.3);
    final slotProtein = proteinGoal * (slotProteinShare[slot] ?? 0.3);

    PlannedMeal? chosen;
    final preferred = chosenOptionIds[slot];
    if (preferred != null) {
      for (final o in candidates) {
        if (o.id == preferred) chosen = _scale(o, slotKcal, byId);
      }
    }
    chosen ??= _best(candidates, slotKcal, slotProtein, byId);
    final picked = chosen;

    final alternatives = <PlannedMeal>[];
    for (final o in candidates) {
      if (o.id == picked.optionId) continue;
      final m = _scale(o, slotKcal, byId);
      final kcalGap = (m.kcal - picked.kcal).abs();
      final proteinGap = (m.protein - picked.protein).abs();
      if (kcalGap <= picked.kcal * alternativeKcalTolerance &&
          proteinGap <= alternativeProteinTolerance) {
        alternatives.add(m);
      }
    }
    alternatives.sort((a, b) {
      final da =
          (a.kcal - picked.kcal).abs() + (a.protein - picked.protein).abs();
      final db =
          (b.kcal - picked.kcal).abs() + (b.protein - picked.protein).abs();
      return da.compareTo(db);
    });

    slots.add(
      SlotPlan(
        slot: slot,
        window: window,
        meal: picked,
        alternatives: alternatives.take(3).toList(),
        targetKcal: slotKcal,
        targetProtein: slotProtein,
      ),
    );
    kcal += picked.kcal;
    protein += picked.protein;
    carbs += picked.carbs;
    fat += picked.fat;
  }

  return DayMeals(
    timeline: timeline,
    slots: slots,
    plannedKcal: kcal,
    plannedProtein: protein,
    plannedCarbs: carbs,
    plannedFat: fat,
  );
}

/// The option that needs the least distortion and covers the protein target.
PlannedMeal _best(
  List<MealOption> candidates,
  double slotKcal,
  double slotProtein,
  Map<String, PlanFood> foods,
) {
  PlannedMeal? best;
  var bestScore = double.infinity;
  for (final o in candidates) {
    final base = _kcalOf(o.items, foods);
    final rawScale = base <= 0 ? 1.0 : slotKcal / base;
    final m = _scale(o, slotKcal, foods);
    final distortion = (rawScale - 1).abs().clamp(0.0, 2.0).toDouble() * 60;
    final proteinGap =
        (slotProtein - m.protein).clamp(0.0, 200.0).toDouble() * 1.6;
    final score = distortion + proteinGap;
    if (score < bestScore) {
      bestScore = score;
      best = m;
    }
  }
  return best!;
}
