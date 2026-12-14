import 'package:flutter_test/flutter_test.dart';
import 'package:sahha/data/food_cache.dart';
import 'package:sahha/data/food_units.dart';

void main() {
  test('names normalise so Arabic spellings share one cache entry', () {
    expect(FoodCache.normalize('  كُشَري '), FoodCache.normalize('كشرى'));
    expect(FoodCache.normalize('أرز'), FoodCache.normalize('ارز'));
    expect(FoodCache.normalize('Grilled  CHICKEN'), 'grilled chicken');
  });

  test('cache key is food plus unit', () {
    expect(
      FoodCache.keyFor('بيض', FoodUnit.piece),
      isNot(FoodCache.keyFor('بيض', FoodUnit.gram)),
    );
    expect(FoodCache.keyFor(' Egg ', FoodUnit.piece), 'egg|piece');
  });

  test('per-100 g and per-unit values scale and convert back', () {
    const g = FoodPer(
      key: 'k',
      name: 'n',
      calories: 154,
      protein: 4.6,
      carbs: 25,
      fat: 3.8,
    );
    expect(g.scaled(250).calories, closeTo(385, 0.01));
    const egg = FoodPer(
      key: 'e|piece',
      name: 'egg',
      calories: 78,
      protein: 6.3,
      carbs: 0.6,
      fat: 5.3,
      unit: FoodUnit.piece,
      gramsPerUnit: 50,
    );
    expect(egg.scaled(3).calories, closeTo(234, 0.01));
    expect(egg.gramsFor(3), 150);
    expect(g.gramsFor(250), 250);
    final back = FoodPer.fromPortion(
      name: 'egg',
      qty: 3,
      unit: FoodUnit.piece,
      calories: 234,
      protein: 18.9,
      carbs: 1.8,
      fat: 15.9,
      gramsPerUnit: 50,
    );
    expect(back.calories, closeTo(78, 0.01));
    final ml = FoodPer.fromPortion(
      name: 'milk',
      qty: 200,
      unit: FoodUnit.ml,
      calories: 130,
      protein: 6.6,
      carbs: 9.6,
      fat: 7,
      gramsPerUnit: 1.03,
    );
    expect(ml.calories, closeTo(65, 0.01));
  });

  test('unit suggestions: eggs in pieces, milk in ml, plain food in grams', () {
    expect(FoodUnit.suggest('بيض مسلوق'), FoodUnit.piece);
    expect(FoodUnit.suggest('Boiled egg'), FoodUnit.piece);
    expect(FoodUnit.suggest('لبن'), FoodUnit.ml);
    expect(FoodUnit.suggest('عسل'), FoodUnit.tbsp);
    expect(FoodUnit.suggest('كشري'), FoodUnit.gram);
  });
}
