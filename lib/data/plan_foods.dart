/// The plan's food library: the meals Omar actually logged, with nutrition per
/// 100 g taken from USDA FoodData Central (not estimated by eye), and the
/// portions he logged them in.
///
/// His log came from a DeepSeek chat where he sent each day's meals with
/// portions; the portions here are his, the numbers are USDA's.
library;

import 'meal_plan.dart';
import 'shift.dart';

class PlanFoods {
  PlanFoods._();

  static const PlanFood cottage = PlanFood(
    id: 'cottage',
    nameEn: 'Cottage cheese (qareesh)',
    nameAr: 'جبنة قريش',
    kcalPer100: 72,
    proteinPer100: 12.4,
    carbsPer100: 2.72,
    fatPer100: 1.02,
    source: 'USDA FDC 173417 (cottage, lowfat 1%)',
  );

  static const PlanFood whiteCheese = PlanFood(
    id: 'white_cheese',
    nameEn: 'White cheese',
    nameAr: 'جبنة بيضاء',
    kcalPer100: 299,
    proteinPer100: 18.1,
    carbsPer100: 2.98,
    fatPer100: 23.8,
    source: 'USDA FDC 172223 (queso fresco)',
  );

  static const PlanFood baladiLoaf = PlanFood(
    id: 'baladi_loaf',
    nameEn: 'Whole-grain baladi loaf',
    nameAr: 'رغيف عيش حبة كاملة',
    kcalPer100: 252,
    proteinPer100: 12.4,
    carbsPer100: 42.7,
    fatPer100: 3.5,
    source: 'USDA FDC 172688 (bread, whole-wheat)',
  );

  static const PlanFood oats = PlanFood(
    id: 'oats',
    nameEn: 'Oats, dry',
    nameAr: 'شوفان (جاف)',
    kcalPer100: 379,
    proteinPer100: 13.2,
    carbsPer100: 67.7,
    fatPer100: 6.52,
    source: 'USDA FDC 173904 (oats, dry)',
  );

  static const PlanFood buffaloMilk = PlanFood(
    id: 'buffalo_milk',
    nameEn: 'Buffalo milk, full fat',
    nameAr: 'لبن جاموسي كامل الدسم',
    kcalPer100: 97,
    proteinPer100: 3.75,
    carbsPer100: 5.18,
    fatPer100: 6.89,
    source: 'USDA FDC 171280 (milk, indian buffalo)',
  );

  static const PlanFood milk = PlanFood(
    id: 'milk',
    nameEn: 'Whole milk',
    nameAr: 'لبن كامل الدسم',
    kcalPer100: 61,
    proteinPer100: 3.15,
    carbsPer100: 4.8,
    fatPer100: 3.25,
    source: 'USDA FDC 171265 (milk, whole 3.25%)',
  );

  static const PlanFood chicken = PlanFood(
    id: 'chicken',
    nameEn: 'Grilled chicken breast',
    nameAr: 'صدور فراخ مشوية',
    kcalPer100: 165,
    proteinPer100: 31,
    carbsPer100: 0,
    fatPer100: 3.57,
    source: 'USDA FDC 171477 (chicken breast, roasted)',
  );

  static const PlanFood fish = PlanFood(
    id: 'fish',
    nameEn: 'Grilled fish (tilapia)',
    nameAr: 'سمك مشوي (بلطي)',
    kcalPer100: 128,
    proteinPer100: 26.2,
    carbsPer100: 0,
    fatPer100: 2.65,
    source: 'USDA FDC 175177 (tilapia, cooked)',
  );

  static const PlanFood whiteRice = PlanFood(
    id: 'white_rice',
    nameEn: 'White rice, cooked',
    nameAr: 'رز أبيض مطبوخ',
    kcalPer100: 130,
    proteinPer100: 2.69,
    carbsPer100: 28.2,
    fatPer100: 0.28,
    source: 'USDA FDC 168878 (white rice, cooked)',
  );

  static const PlanFood brownRice = PlanFood(
    id: 'brown_rice',
    nameEn: 'Brown rice, cooked',
    nameAr: 'رز بني مطبوخ',
    kcalPer100: 123,
    proteinPer100: 2.74,
    carbsPer100: 25.6,
    fatPer100: 0.97,
    source: 'USDA FDC 169704 (brown rice, cooked)',
  );

  static const PlanFood egg = PlanFood(
    id: 'egg',
    nameEn: 'Boiled egg',
    nameAr: 'بيض مسلوق',
    kcalPer100: 155,
    proteinPer100: 12.6,
    carbsPer100: 1.12,
    fatPer100: 10.6,
    source: 'USDA FDC 173424 (egg, hard-boiled)',
  );

  static const PlanFood tahini = PlanFood(
    id: 'tahini',
    nameEn: 'Tahini',
    nameAr: 'طحينة',
    kcalPer100: 595,
    proteinPer100: 17,
    carbsPer100: 21.2,
    fatPer100: 53.8,
    source: 'USDA FDC 170189 (tahini, roasted)',
  );

  static const PlanFood ghee = PlanFood(
    id: 'ghee',
    nameEn: 'Ghee',
    nameAr: 'سمنة',
    kcalPer100: 900,
    proteinPer100: 0,
    carbsPer100: 0,
    fatPer100: 100,
    source: 'USDA FDC 171314 (ghee)',
  );

  static const PlanFood cornOil = PlanFood(
    id: 'corn_oil',
    nameEn: 'Corn oil',
    nameAr: 'زيت ذرة',
    kcalPer100: 884,
    proteinPer100: 0,
    carbsPer100: 0,
    fatPer100: 100,
    source: 'USDA FDC 169867 (corn and canola oil)',
  );

  static const PlanFood dates = PlanFood(
    id: 'dates',
    nameEn: 'Dates',
    nameAr: 'تمر',
    kcalPer100: 277,
    proteinPer100: 1.81,
    carbsPer100: 75,
    fatPer100: 0.15,
    source: 'USDA FDC 168191 (dates, medjool)',
  );

  static const PlanFood banana = PlanFood(
    id: 'banana',
    nameEn: 'Banana',
    nameAr: 'موزة',
    kcalPer100: 89,
    proteinPer100: 1.09,
    carbsPer100: 22.8,
    fatPer100: 0.33,
    source: 'USDA FDC 173944 (bananas, raw)',
  );

  static const PlanFood greekYogurt = PlanFood(
    id: 'greek_yogurt',
    nameEn: 'Greek yogurt, 2%',
    nameAr: 'زبادي يوناني',
    kcalPer100: 73,
    proteinPer100: 9.95,
    carbsPer100: 3.94,
    fatPer100: 1.92,
    source: 'USDA FDC 170903 (greek yogurt, lowfat)',
  );

  static const PlanFood salad = PlanFood(
    id: 'salad',
    nameEn: 'Mixed salad',
    nameAr: 'سلطة خضرا',
    kcalPer100: 15.9,
    proteinPer100: 1,
    carbsPer100: 3.24,
    fatPer100: 0.24,
    source: 'USDA FDC 169247/170457/169225 (lettuce, tomato, cucumber)',
  );

  static const PlanFood greenBeans = PlanFood(
    id: 'green_beans',
    nameEn: 'Green beans, cooked',
    nameAr: 'فاصوليا خضراء',
    kcalPer100: 35,
    proteinPer100: 1.89,
    carbsPer100: 7.88,
    fatPer100: 0.28,
    source: 'USDA FDC 169141 (green beans, boiled)',
  );

  static const PlanFood cabbage = PlanFood(
    id: 'cabbage',
    nameEn: 'Cabbage',
    nameAr: 'كرنب',
    kcalPer100: 25,
    proteinPer100: 1.28,
    carbsPer100: 5.8,
    fatPer100: 0.1,
    source: 'USDA FDC 169975 (cabbage, raw)',
  );

  static const PlanFood pepper = PlanFood(
    id: 'pepper',
    nameEn: 'Sweet pepper',
    nameAr: 'فلفل ألوان',
    kcalPer100: 26,
    proteinPer100: 0.99,
    carbsPer100: 6.03,
    fatPer100: 0.3,
    source: 'USDA FDC 170108 (peppers, sweet, red)',
  );

  static const PlanFood tomato = PlanFood(
    id: 'tomato',
    nameEn: 'Tomato',
    nameAr: 'طماطم',
    kcalPer100: 18,
    proteinPer100: 0.88,
    carbsPer100: 3.89,
    fatPer100: 0.2,
    source: 'USDA FDC 170457 (tomatoes, raw)',
  );

  static const List<PlanFood> all = [
    cottage,
    whiteCheese,
    baladiLoaf,
    oats,
    buffaloMilk,
    milk,
    chicken,
    fish,
    whiteRice,
    brownRice,
    egg,
    tahini,
    ghee,
    cornOil,
    dates,
    banana,
    greekYogurt,
    salad,
    greenBeans,
    cabbage,
    pepper,
    tomato,
  ];

  static final Map<String, PlanFood> byId = {for (final f in all) f.id: f};

  /// Meals built from the ones he logged, in the portions he logged them.
  static const List<MealOption> options = [
    // Main meal: protein + rice + salad, or eggs and cheese with a loaf.
    MealOption(
      id: 'main_chicken_rice',
      slot: MealSlot.main,
      items: [
        PlanItem('chicken', 200),
        PlanItem('white_rice', 200),
        PlanItem('salad', 100),
        PlanItem('corn_oil', 5),
      ],
    ),
    MealOption(
      id: 'main_fish_rice',
      slot: MealSlot.main,
      items: [
        PlanItem('fish', 250),
        PlanItem('brown_rice', 200),
        PlanItem('salad', 100),
        PlanItem('corn_oil', 5),
      ],
    ),
    MealOption(
      id: 'main_eggs_cheese',
      slot: MealSlot.main,
      items: [
        PlanItem('egg', 100),
        PlanItem('white_cheese', 50),
        PlanItem('baladi_loaf', 100),
        PlanItem('salad', 100),
      ],
    ),
    MealOption(
      id: 'main_oats_milk',
      slot: MealSlot.main,
      items: [
        PlanItem('oats', 80),
        PlanItem('buffalo_milk', 400),
        PlanItem('banana', 120),
      ],
    ),
    MealOption(
      id: 'main_cottage_loaf',
      slot: MealSlot.main,
      items: [
        PlanItem('cottage', 200),
        PlanItem('baladi_loaf', 100),
        PlanItem('salad', 100),
        PlanItem('corn_oil', 5),
      ],
    ),
    MealOption(
      id: 'main_chicken_veg',
      slot: MealSlot.main,
      items: [
        PlanItem('chicken', 200),
        PlanItem('green_beans', 150),
        PlanItem('baladi_loaf', 80),
      ],
    ),

    // Mid-shift snack: light, protein first.
    MealOption(
      id: 'snack_cottage_tomato',
      slot: MealSlot.snack,
      items: [PlanItem('cottage', 150), PlanItem('tomato', 100)],
    ),
    MealOption(
      id: 'snack_yogurt_banana',
      slot: MealSlot.snack,
      items: [PlanItem('greek_yogurt', 170), PlanItem('banana', 100)],
    ),
    MealOption(
      id: 'snack_dates_cottage',
      slot: MealSlot.snack,
      items: [PlanItem('dates', 30), PlanItem('cottage', 120)],
    ),
    MealOption(
      id: 'snack_eggs_pepper',
      slot: MealSlot.snack,
      items: [PlanItem('egg', 100), PlanItem('pepper', 80)],
    ),

    // After the shift, before sleep: small.
    MealOption(
      id: 'light_cottage_loaf',
      slot: MealSlot.light,
      items: [
        PlanItem('cottage', 150),
        PlanItem('baladi_loaf', 60),
        PlanItem('salad', 100),
      ],
    ),
    MealOption(
      id: 'light_chicken_veg',
      slot: MealSlot.light,
      items: [
        PlanItem('chicken', 120),
        PlanItem('cabbage', 150),
        PlanItem('green_beans', 100),
      ],
    ),
    MealOption(
      id: 'light_oats_milk',
      slot: MealSlot.light,
      items: [PlanItem('oats', 40), PlanItem('milk', 200)],
    ),
    MealOption(
      id: 'light_yogurt_dates',
      slot: MealSlot.light,
      items: [PlanItem('greek_yogurt', 200), PlanItem('dates', 20)],
    ),
    MealOption(
      id: 'light_eggs_salad',
      slot: MealSlot.light,
      items: [PlanItem('egg', 100), PlanItem('salad', 150)],
    ),
  ];
}
