import 'package:flutter_test/flutter_test.dart';
import 'package:sahha/services/barcode_lookup.dart';

Map<String, dynamic> _response(
  Map<String, dynamic> product, {
  int status = 1,
}) => {'status': status, 'product': product};

void main() {
  test('reads per-100 g values from an Open Food Facts answer', () {
    final product = BarcodeProduct.fromJson(
      _response({
        'code': '3017620422003',
        'product_name': 'Nutella',
        'brands': 'Ferrero, Nutella',
        'quantity': '400 g',
        'nutriments': {
          'energy-kcal_100g': 539,
          'proteins_100g': 6.3,
          'carbohydrates_100g': 57.5,
          'fat_100g': 30.9,
        },
      }),
    );

    expect(product, isNotNull);
    expect(product!.name, 'Nutella');
    expect(product.brand, 'Ferrero');
    expect(product.calories, 539);
    expect(product.protein, 6.3);
    expect(product.carbs, 57.5);
    expect(product.fat, 30.9);
    expect(product.label, 'Nutella · Ferrero');
  });

  test('falls back to kilojoules when kcal is missing', () {
    final product = BarcodeProduct.fromJson(
      _response({
        'code': '123',
        'product_name': 'Juice',
        'nutriments': {'energy_100g': 209.2, 'carbohydrates_100g': 12},
      }),
    );

    expect(product!.calories, closeTo(50, 0.5));
  });

  test('uses the Arabic name when there is no English one', () {
    final product = BarcodeProduct.fromJson(
      _response({
        'code': '6221035001',
        'product_name': '',
        'product_name_ar': 'جبنة بيضاء',
        'nutriments': {'energy-kcal_100g': 250, 'fat_100g': 20},
      }),
    );

    expect(product!.name, 'جبنة بيضاء');
    expect(product.label, 'جبنة بيضاء');
  });

  test('a product that is not in the database is a normal null', () {
    expect(BarcodeProduct.fromJson(_response(const {}, status: 0)), isNull);
  });

  test('a product with no nutrition at all is skipped', () {
    final product = BarcodeProduct.fromJson(
      _response({
        'code': '999',
        'product_name': 'Mystery',
        'nutriments': {'salt_100g': 1.2},
      }),
    );
    expect(product, isNull);
  });

  test('a product with no name is skipped', () {
    final product = BarcodeProduct.fromJson(
      _response({
        'code': '998',
        'nutriments': {'energy-kcal_100g': 100},
      }),
    );
    expect(product, isNull);
  });

  test('only real barcode shapes are accepted', () {
    expect(BarcodeLookupService.looksLikeBarcode('3017620422003'), isTrue);
    expect(BarcodeLookupService.looksLikeBarcode(' 6221035001234 '), isTrue);
    expect(BarcodeLookupService.looksLikeBarcode('123'), isFalse);
    expect(BarcodeLookupService.looksLikeBarcode('hello'), isFalse);
    expect(BarcodeLookupService.looksLikeBarcode(''), isFalse);
  });

  test('the food it hands the form is per 100 g with a barcode key', () {
    final food = const BarcodeProduct(
      code: '3017620422003',
      name: 'Nutella',
      brand: 'Ferrero',
      calories: 539,
      protein: 6.3,
      carbs: 57.5,
      fat: 30.9,
    ).toFood();

    expect(food.key, 'barcode:3017620422003|g');
    expect(food.name, 'Nutella · Ferrero');
    expect(food.calories, 539);
    expect(food.unit.base, 100);
    expect(food.scaled(30).calories, closeTo(161.7, 0.1));
  });
}
