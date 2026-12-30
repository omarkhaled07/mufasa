import 'package:flutter_test/flutter_test.dart';
import 'package:sahha/data/settings_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the Groq key survives a save and a reload of the repository',
      () async {
    SharedPreferences.setMockInitialValues({});
    final repo = SettingsRepository();
    await repo.save(
      const AppSettings(geminiApiKey: 'gem', groqApiKey: 'gsk_the_real_key'),
    );
    // a fresh repository reads what is on the device, like a restart does
    final reloaded = await SettingsRepository().load();
    expect(reloaded.groqApiKey, 'gsk_the_real_key');
    expect(reloaded.geminiApiKey, 'gem');
    expect(reloaded.hasGroqKey, isTrue);
  });

  test('saving through copyWith keeps the key and the coach note', () async {
    SharedPreferences.setMockInitialValues({});
    final repo = SettingsRepository();
    const first = AppSettings(
      groqApiKey: 'gsk_the_real_key',
      coachNote: 'eat more protein',
      checkInWeek: '2026-12-21',
    );
    await repo.save(first);
    final onDevice = await SettingsRepository().load();
    // this is what the Settings screen does when he presses Save
    await repo.save(onDevice.copyWith(calorieGoal: 2400));
    final after = await SettingsRepository().load();
    expect(after.groqApiKey, 'gsk_the_real_key');
    expect(after.coachNote, 'eat more protein');
    expect(after.checkInWeek, '2026-12-21');
    expect(after.calorieGoal, 2400);
  });

  test('a key pasted with a line break is stored clean', () async {
    SharedPreferences.setMockInitialValues({});
    await SettingsRepository().save(
      const AppSettings(groqApiKey: 'gsk_abc\n'),
    );
    expect((await SettingsRepository().load()).groqApiKey, 'gsk_abc');
  });
}
