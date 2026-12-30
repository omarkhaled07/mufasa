import 'package:flutter_test/flutter_test.dart';
import 'package:sahha/data/food_units.dart';

void main() {
  test('white rice is measured in grams, not pieces', () {
    expect(FoodUnit.suggest('رز ابيض'), FoodUnit.gram);
    expect(FoodUnit.suggest('أرز أبيض'), FoodUnit.gram);
    expect(FoodUnit.suggest('white rice'), FoodUnit.gram);
  });

  test('foods that really are counted in pieces still are', () {
    expect(FoodUnit.suggest('بيض'), FoodUnit.piece);
    expect(FoodUnit.suggest('بيضة مسلوقة'), FoodUnit.piece);
    expect(FoodUnit.suggest('عيش بلدي'), FoodUnit.piece);
    expect(FoodUnit.suggest('موز'), FoodUnit.piece);
    expect(FoodUnit.suggest('2 eggs'), FoodUnit.piece);
  });

  test('drinks and spoons still get their own unit', () {
    expect(FoodUnit.suggest('لبن'), FoodUnit.ml);
    expect(FoodUnit.suggest('شاي'), FoodUnit.ml);
    expect(FoodUnit.suggest('عسل'), FoodUnit.tbsp);
    expect(FoodUnit.suggest('كشري'), FoodUnit.gram);
  });
}
