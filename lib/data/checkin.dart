import 'date_utils.dart';

/// The Monday of the week a date falls in, as a dateKey. Weeks start Monday.
String mondayKey(DateTime day) =>
    dateKey(day.subtract(Duration(days: day.weekday - 1)));

/// True when this week has not been checked in yet.
bool checkInDue({required String lastWeek, required DateTime now}) =>
    mondayKey(now) != lastWeek;

/// Calorie change for the week after the check-in answer: 'easy' means last
/// week felt too easy, so the target goes up; 'hard' brings it down.
double checkInAdjustment(String answer) => switch (answer) {
  'easy' => 150,
  'hard' => -150,
  _ => 0,
};
