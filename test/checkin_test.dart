import 'package:flutter_test/flutter_test.dart';
import 'package:sahha/data/checkin.dart';

void main() {
  test('weeks are keyed by their Monday', () {
    // Sunday 13 Dec 2026 belongs to the week starting Monday 7 Dec.
    expect(mondayKey(DateTime(2026, 12, 13)), '2026-12-07');
    expect(mondayKey(DateTime(2026, 12, 7)), '2026-12-07');
    expect(mondayKey(DateTime(2026, 12, 14)), '2026-12-14');
  });

  test('the prompt is due once per week, not once per day', () {
    final sunday = DateTime(2026, 12, 13);
    final monday = DateTime(2026, 12, 14);
    expect(checkInDue(lastWeek: '', now: sunday), isTrue);
    expect(checkInDue(lastWeek: '2026-12-07', now: sunday), isFalse);
    expect(checkInDue(lastWeek: '2026-12-07', now: monday), isTrue);
  });

  test('the answer moves the target in the right direction', () {
    expect(checkInAdjustment('easy'), 150);
    expect(checkInAdjustment('same'), 0);
    expect(checkInAdjustment('hard'), -150);
    expect(checkInAdjustment('nonsense'), 0);
  });
}
