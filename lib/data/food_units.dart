/// Units a food can be measured in.
enum FoodUnit {
  gram('g', 'grams', 100),
  piece(
    'piece',
    'one piece (a typical single item, for example one large egg or one slice-sized piece of bread as usually counted)',
    1,
  ),
  ml('ml', 'milliliters', 100),
  cup('cup', 'one cup (240 ml)', 1),
  tbsp('tbsp', 'one tablespoon (15 ml)', 1),
  tsp('tsp', 'one teaspoon (5 ml)', 1),
  slice('slice', 'one slice', 1),
  serving(
    'serving',
    'one serving (a typical single portion as usually served or eaten)',
    1,
  );

  const FoodUnit(this.key, this.promptEn, this.base);

  final String key;
  final String promptEn;

  /// Quantity the stored per-unit values refer to: 100 for g and ml, 1 for
  /// counted units.
  final double base;

  bool get isMeasure => this == gram || this == ml;

  static FoodUnit fromKey(String? key) => FoodUnit.values.firstWhere(
    (u) => u.key == key,
    orElse: () => FoodUnit.gram,
  );

  /// Units a food is usually counted in, from its name (Arabic or English).
  /// Only a starting point; a remembered choice wins over it.
  static FoodUnit suggest(String name) {
    final n = name.toLowerCase();
    bool has(List<String> words) => words.any(n.contains);
    if (has([
      'بيض',
      'egg',
      'تمر',
      'date',
      'عيش',
      'رغيف',
      'bread',
      'loaf',
      'موز',
      'banana',
      'تفاح',
      'apple',
      'برتقال',
      'orange',
      'طعمي',
      'falafel',
      'taameya',
      'سمبوسك',
      'samosa',
      'بسكويت',
      'biscuit',
    ])) {
      return FoodUnit.piece;
    }
    if (has([
      'لبن',
      'حليب',
      'milk',
      'عصير',
      'juice',
      'مياه',
      'water',
      'شاي',
      'tea',
      'قهو',
      'coffee',
      'soda',
      'بيبسي',
      'pepsi',
    ])) {
      return FoodUnit.ml;
    }
    if (has([
      'عسل',
      'honey',
      'سكر',
      'sugar',
      'زيت',
      'oil',
      'سمن',
      'ghee',
      'زبدة',
      'butter',
      'طحينة',
      'tahini',
    ])) {
      return FoodUnit.tbsp;
    }
    return FoodUnit.gram;
  }
}
