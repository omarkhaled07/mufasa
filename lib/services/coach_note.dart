import '../data/week_review.dart';

/// Builds the one message the coach sees: his own numbers for the week, and
/// nothing else. No photos, no names, no free text from anywhere.
String buildCoachSummary({
  required WeekReview review,
  required String language,
  double? weightKg,
  double? weightChangeKg,
  int streakDays = 0,
}) {
  final buffer = StringBuffer();
  buffer.writeln(
    'Language: ${language == 'ar' ? 'Egyptian Arabic' : 'English'}',
  );
  buffer.writeln(
    'Days logged this week: ${review.daysLogged} of ${review.daysInWeek}',
  );
  buffer.writeln(
    'Average calories on logged days: ${review.avgCalories.round()} kcal',
  );
  buffer.writeln(
    'Average protein on logged days: ${review.avgProtein.round()} g',
  );
  buffer.writeln('Workouts finished: ${review.workouts}');
  if (weightKg != null) {
    buffer.writeln('Current body weight: ${weightKg.toStringAsFixed(1)} kg');
  }
  final change = weightChangeKg ?? review.weightChangeKg;
  if (change != null) {
    buffer.writeln('Weight change this week: ${change.toStringAsFixed(1)} kg');
  }
  if (streakDays > 0) buffer.writeln('Consecutive training weeks: $streakDays');
  return buffer.toString().trim();
}

/// The instruction sent with [buildCoachSummary].
String coachPrompt(String language) => language == 'ar'
    ? 'انت مدرب لياقة. دي أرقام المتدرب لآخر أسبوع. اكتب له ٣ جمل قصيرة بالعامية المصرية: '
          'حاجة واحدة عملها صح، وحاجة واحدة يعملها الأسبوع الجاي، وملاحظة واحدة عن البروتين أو الوزن. '
          'متكتبش أي حاجة مش موجودة في الأرقام، ومتكتبش قوائم ولا مقدمات.'
    : 'You are a strength and nutrition coach. Here are the client numbers for last week. '
          'Write three short sentences: one thing they did well, one change for next week, and one '
          'note on protein or body weight. Use only these numbers, no lists, no preamble.';
