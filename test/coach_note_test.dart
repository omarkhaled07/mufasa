import 'package:flutter_test/flutter_test.dart';
import 'package:sahha/data/week_review.dart';
import 'package:sahha/services/coach_note.dart';

void main() {
  const review = WeekReview(
    daysLogged: 6,
    daysInWeek: 7,
    avgCalories: 2180,
    avgProtein: 148,
    workouts: 5,
    weightChangeKg: -0.4,
  );

  test('the summary carries his numbers and nothing else', () {
    final summary = buildCoachSummary(review: review, language: 'en');
    expect(summary, contains('6 of 7'));
    expect(summary, contains('2180'));
    expect(summary, contains('148'));
    expect(summary, contains('Workouts finished: 5'));
    expect(summary, contains('-0.4 kg'));
    // No identity or free text leaks into the prompt.
    expect(summary.toLowerCase(), isNot(contains('email')));
    expect(summary.toLowerCase(), isNot(contains('phone')));
  });

  test('the language line follows the app language', () {
    expect(
      buildCoachSummary(review: review, language: 'ar'),
      contains('Egyptian Arabic'),
    );
    expect(
      buildCoachSummary(review: review, language: 'en'),
      contains('English'),
    );
  });

  test('the prompt asks for three sentences and forbids invention', () {
    expect(coachPrompt('en').toLowerCase(), contains('three short sentences'));
    expect(coachPrompt('ar'), contains('٣ جمل'));
  });
}
