import 'package:flutter_test/flutter_test.dart';
import 'package:sahha/data/settings_repository.dart';

void main() {
  test('copyWith keeps every field it was given and every field it was not',
      () {
    const base = AppSettings(
      geminiApiKey: 'g-key',
      checkInWeek: '2026-12-21',
      coachNote: 'a note',
      coachNoteWeek: '2026-12-21',
    );
    final withGroq = base.copyWith(groqApiKey: 'groq-key');
    expect(withGroq.groqApiKey, 'groq-key');
    expect(withGroq.geminiApiKey, 'g-key');
    expect(withGroq.checkInWeek, '2026-12-21');
    expect(withGroq.coachNote, 'a note');
    expect(withGroq.coachNoteWeek, '2026-12-21');
  });

  test('saving another field does not wipe the Groq key', () {
    final withGroq = const AppSettings(groqApiKey: 'groq-key');
    final saved = withGroq.copyWith(calorieGoal: 2400);
    expect(saved.groqApiKey, 'groq-key');
    expect(saved.calorieGoal, 2400);
    expect(saved.hasGroqKey, isTrue);
  });
}
