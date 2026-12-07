import '../data/models.dart';
import 'app_strings.dart';

/// Names of stored items in the language currently selected.
String dishName(Dish dish) => S.isAr ? dish.nameAr : dish.nameEn;
String dishServing(Dish dish) => S.isAr ? dish.servingAr : dish.servingEn;
String exerciseName(Exercise exercise) =>
    S.isAr ? exercise.nameAr : exercise.nameEn;

String routineName(Routine routine) =>
    S.isAr && routine.nameAr.isNotEmpty ? routine.nameAr : routine.name;

/// Equipment keys stored in the database, with labels in both languages.
const List<String> equipmentKeys = [
  '',
  'barbell',
  'dumbbell',
  'machine',
  'cable',
  'bodyweight',
  'other',
];

String equipmentLabel(String key) {
  const en = {
    '': '-',
    'barbell': 'Barbell',
    'dumbbell': 'Dumbbell',
    'machine': 'Machine',
    'cable': 'Cable',
    'bodyweight': 'Bodyweight',
    'other': 'Other',
  };
  const ar = {
    '': '-',
    'barbell': 'بار',
    'dumbbell': 'دامبل',
    'machine': 'جهاز',
    'cable': 'كابل',
    'bodyweight': 'وزن الجسم',
    'other': 'تاني',
  };
  final table = S.isAr ? ar : en;
  return table[key] ?? key;
}
