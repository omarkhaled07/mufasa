import 'dart:convert';

import 'package:http/http.dart' as http;

import '../data/food_cache.dart';
import '../data/food_units.dart';

/// One packaged product from Open Food Facts, with values per 100 g.
class BarcodeProduct {
  const BarcodeProduct({
    required this.code,
    required this.name,
    this.brand = '',
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    this.quantity = '',
  });

  final String code;
  final String name;
  final String brand;

  /// Per 100 g (or 100 ml for drinks).
  final double calories;
  final double protein;
  final double carbs;
  final double fat;

  /// The size printed on the pack, for example "500 g".
  final String quantity;

  /// Shown in the meal form and saved with the meal.
  String get label => brand.isEmpty ? name : '$name · $brand';

  /// Reads an Open Food Facts v2 product response. Returns null when the
  /// product is missing or has no usable nutrition.
  static BarcodeProduct? fromJson(Map<String, dynamic> json) {
    final status = (json['status'] as num?)?.toInt();
    final raw = json['product'];
    if (status != 1 || raw is! Map) return null;
    final product = raw.cast<String, dynamic>();
    final nutriments = product['nutriments'];
    if (nutriments is! Map) return null;
    final n = nutriments.cast<String, dynamic>();

    double value(String key) {
      final v = n[key];
      return v is num ? v.toDouble() : 0;
    }

    var kcal = value('energy-kcal_100g');
    if (kcal <= 0) {
      final kj = value('energy_100g');
      if (kj > 0) kcal = kj / 4.184;
    }
    final protein = value('proteins_100g');
    final carbs = value('carbohydrates_100g');
    final fat = value('fat_100g');
    if (kcal <= 0 && protein <= 0 && carbs <= 0 && fat <= 0) return null;

    String text(Object? v) => v is String ? v.trim() : '';
    var name = text(product['product_name']);
    if (name.isEmpty) name = text(product['product_name_ar']);
    if (name.isEmpty) name = text(product['generic_name']);
    if (name.isEmpty) return null;

    final brands = text(product['brands']);
    return BarcodeProduct(
      code: text(product['code']),
      name: name,
      brand: brands.split(',').first.trim(),
      calories: kcal,
      protein: protein,
      carbs: carbs,
      fat: fat,
      quantity: text(product['quantity']),
    );
  }

  FoodPer toFood() => FoodPer(
        key: 'barcode:$code|${FoodUnit.gram.key}',
        name: label,
        calories: calories,
        protein: protein,
        carbs: carbs,
        fat: fat,
        unit: FoodUnit.gram,
        source: 'barcode',
      );
}

/// What went wrong, in terms the screen can explain.
enum BarcodeError { network, server, unknown }

class BarcodeException implements Exception {
  const BarcodeException(this.kind);

  final BarcodeError kind;
}

/// Looks a barcode up on Open Food Facts and keeps the answer on the phone, so
/// the same product is instant and offline next time.
class BarcodeLookupService {
  BarcodeLookupService({http.Client? client, FoodCache? cache})
      : _client = client ?? http.Client(),
        _cache = cache ?? FoodCache();

  final http.Client _client;
  final FoodCache _cache;

  static const _host = 'https://world.openfoodfacts.org';
  static const _fields =
      'code,product_name,product_name_ar,generic_name,brands,quantity,nutriments';

  static bool looksLikeBarcode(String raw) =>
      RegExp(r'^\d{8,14}$').hasMatch(raw.trim());

  /// Cached copy first, then Open Food Facts. Null means "not in the
  /// database", which is a normal answer, not an error.
  Future<BarcodeProduct?> lookup(String code) async {
    final clean = code.trim();
    if (!looksLikeBarcode(clean)) return null;

    final cached = await _cache.byKey(
        'barcode:$clean|${FoodUnit.gram.key}');
    if (cached != null) return _fromFood(cached);

    final Map<String, dynamic> json;
    try {
      final response = await _client.get(
        Uri.parse('$_host/api/v2/product/$clean.json?fields=$_fields'),
        headers: const {'User-Agent': 'Mufasa/0.10.1 (personal food tracker)'},
      ).timeout(const Duration(seconds: 15));
      if (response.statusCode == 404) return null;
      if (response.statusCode != 200) {
        throw const BarcodeException(BarcodeError.server);
      }
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) return null;
      json = decoded;
    } on BarcodeException {
      rethrow;
    } catch (_) {
      throw const BarcodeException(BarcodeError.network);
    }

    final product = BarcodeProduct.fromJson(json);
    if (product == null) return null;
    try {
      await _cache.put(product.toFood());
    } catch (_) {
      // A cache miss only costs a second lookup; never fail the scan for it.
    }
    return product;
  }

  BarcodeProduct _fromFood(FoodPer food) => BarcodeProduct(
        code: food.key.split(':').last.split('|').first,
        name: food.name,
        calories: food.calories,
        protein: food.protein,
        carbs: food.carbs,
        fat: food.fat,
      );
}
