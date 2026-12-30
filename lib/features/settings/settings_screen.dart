import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_strings.dart';
import '../../services/vision_service.dart';
import '../../state/app_state.dart';
import '../../theme.dart';
import '../../widgets/common.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _key;
  late final TextEditingController _cal;
  late final TextEditingController _restCal;
  late final TextEditingController _pro;
  late final TextEditingController _carb;
  late final TextEditingController _fat;
  late final TextEditingController _models;
  late final TextEditingController _groq;
  bool _keyBusy = false;
  String? _keyResult;

  @override
  void initState() {
    super.initState();
    final s = context.read<SettingsState>().settings;
    _key = TextEditingController(text: s.geminiApiKey);
    _cal = TextEditingController(text: s.calorieGoal.round().toString());
    _restCal = TextEditingController(
      text: s.restCalorieGoal.round().toString(),
    );
    _pro = TextEditingController(text: s.proteinGoal.round().toString());
    _carb = TextEditingController(text: s.carbsGoal.round().toString());
    _fat = TextEditingController(text: s.fatGoal.round().toString());
    _models = TextEditingController(text: s.visionModels);
    _groq = TextEditingController(text: s.groqApiKey);
  }

  @override
  void dispose() {
    for (final c in [_key, _cal, _restCal, _pro, _carb, _fat, _models]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final state = context.read<SettingsState>();
    final messenger = ScaffoldMessenger.of(context);
    final adaptive = state.settings.adaptiveEnabled;
    await state.save(
      state.settings.copyWith(
        geminiApiKey: VisionService.normalizeKey(_key.text),
        groqApiKey: VisionService.normalizeKey(_groq.text),
        calorieGoal: adaptive ? null : parseNum(_cal.text),
        restCalorieGoal: adaptive ? null : parseNum(_restCal.text),
        proteinGoal: parseNum(_pro.text),
        carbsGoal: parseNum(_carb.text),
        fatGoal: parseNum(_fat.text),
        visionModels: _models.text.trim(),
      ),
    );
    messenger.showSnackBar(SnackBar(content: Text(S.saved)));
  }

  Future<void> _setAdaptive(SettingsState state, bool on) async {
    final adaptive = context.read<AdaptiveState>();
    await state.save(state.settings.copyWith(adaptiveEnabled: on));
    if (on) await adaptive.maybeWeeklyUpdate();
  }

  Future<void> _setGoalMode(SettingsState state, String mode) async {
    final adaptive = context.read<AdaptiveState>();
    await state.save(state.settings.copyWith(goalMode: mode));
    await adaptive.maybeWeeklyUpdate();
  }

  Future<void> _setPace(SettingsState state, String pace) async {
    final adaptive = context.read<AdaptiveState>();
    await state.save(state.settings.copyWith(goalPace: pace));
    await adaptive.maybeWeeklyUpdate();
  }

  /// A goal the app works out for him: shown, not typed.
  Widget _readOnly(String label, String value) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.labelSmall),
          const SizedBox(height: 2),
          NumText(value, style: theme.textTheme.titleMedium),
        ],
      ),
    );
  }

  Widget _num(TextEditingController c, String label) => TextField(
    controller: c,
    keyboardType: TextInputType.number,
    decoration: InputDecoration(labelText: label),
  );

  Widget _two(Widget a, Widget b) => Row(
    children: [
      Expanded(child: a),
      const SizedBox(width: Gap.m),
      Expanded(child: b),
    ],
  );

  /// One tiny live call, so a failing key names the real reason instead of
  /// leaving the user to guess.
  Future<void> _testKey() async {
    setState(() {
      _keyBusy = true;
      _keyResult = null;
    });
    try {
      final svc = VisionService(
        apiKey: _key.text,
        models: VisionService.parseModels(_models.text),
      );
      // Reachability first: it separates "this phone cannot reach Google" from
      // "the model call itself failed", and it needs no valid key.
      final reach = await svc.reachability();
      if (reach.verdict != NetworkVerdict.ok) {
        final what = reach.verdict == NetworkVerdict.offline
            ? S.errOffline
            : S.errApiBlocked;
        if (mounted) {
          setState(() => _keyResult = '$what: ${reach.cause ?? ''}');
        }
        return;
      }
      await svc.weeklyCoachNote(
        prompt: 'Reply with the single word: OK',
        summary: '',
      );
      if (mounted) setState(() => _keyResult = S.testKeyOk);
    } on ScanException catch (e) {
      if (mounted)
        setState(() => _keyResult = '${_errTitle(e.kind)}: ${e.details}');
    } catch (e) {
      if (mounted) setState(() => _keyResult = '$e');
    } finally {
      if (mounted) setState(() => _keyBusy = false);
    }
  }

  static String _errTitle(ScanErrorKind kind) => switch (kind) {
    ScanErrorKind.noKey => S.errNoKey,
    ScanErrorKind.invalidKey => S.errInvalidKey,
    ScanErrorKind.network => S.errNetwork,
    ScanErrorKind.timeout => S.errTimeout,
    ScanErrorKind.quota => S.errQuota,
    ScanErrorKind.modelNotFound => S.errModel,
    ScanErrorKind.emptyResponse => S.errEmpty,
    ScanErrorKind.server => S.errServer,
    ScanErrorKind.badRequest => S.errBadRequest,
    ScanErrorKind.blocked => S.errBlocked,
    ScanErrorKind.unknown => S.errUnknown,
  };

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsState>();
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(S.settings)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Gap.l, Gap.xs, Gap.l, Gap.xxl),
        children: [
          SectionHeader(S.language),
          SectionCard(
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<String>(
                segments: [
                  ButtonSegment(value: 'en', label: Text(S.english)),
                  ButtonSegment(value: 'ar', label: Text(S.arabic)),
                ],
                selected: {settings.settings.language},
                onSelectionChanged: (value) =>
                    settings.setLanguage(value.first),
              ),
            ),
          ),
          SectionHeader(S.t('adaptiveTitle')),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            S.t('adaptiveToggle'),
                            style: theme.textTheme.titleSmall,
                          ),
                          const SizedBox(height: Gap.xs),
                          Text(
                            S.t('adaptiveToggleHint'),
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: Gap.m),
                    Switch(
                      value: settings.settings.adaptiveEnabled,
                      onChanged: (on) => _setAdaptive(settings, on),
                    ),
                  ],
                ),
                if (settings.settings.adaptiveEnabled) ...[
                  const SizedBox(height: Gap.l),
                  Text(
                    S.t('adaptiveGoalMode'),
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: Gap.s),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<String>(
                      showSelectedIcon: false,
                      segments: [
                        ButtonSegment(
                          value: 'lose',
                          label: Text(S.t('adaptiveLose')),
                        ),
                        ButtonSegment(
                          value: 'maintain',
                          label: Text(S.t('adaptiveKeep')),
                        ),
                        ButtonSegment(
                          value: 'gain',
                          label: Text(S.t('adaptiveGain')),
                        ),
                      ],
                      selected: {settings.settings.goalMode},
                      onSelectionChanged: (value) =>
                          _setGoalMode(settings, value.first),
                    ),
                  ),
                  if (settings.settings.goalMode != 'maintain') ...[
                    const SizedBox(height: Gap.l),
                    Text(S.t('adaptivePace'), style: theme.textTheme.bodySmall),
                    const SizedBox(height: Gap.s),
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<String>(
                        showSelectedIcon: false,
                        segments: [
                          ButtonSegment(
                            value: 'gentle',
                            label: Text(S.t('adaptivePaceGentle')),
                          ),
                          ButtonSegment(
                            value: 'steady',
                            label: Text(S.t('adaptivePaceSteady')),
                          ),
                          ButtonSegment(
                            value: 'fast',
                            label: Text(S.t('adaptivePaceFast')),
                          ),
                        ],
                        selected: {settings.settings.goalPace},
                        onSelectionChanged: (value) =>
                            _setPace(settings, value.first),
                      ),
                    ),
                    const SizedBox(height: Gap.xs),
                    Text(
                      S
                          .t('adaptivePaceKg')
                          .replaceAll(
                            '{x}',
                            '${settings.settings.paceKgPerWeek}',
                          ),
                      style: theme.textTheme.labelSmall,
                    ),
                  ],
                  const SizedBox(height: Gap.l),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          S.t('adaptiveComputedGoals'),
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                      NumText(
                        '${fmtInt(settings.settings.calorieGoal)} / '
                        '${fmtInt(settings.settings.restCalorieGoal)} ${S.kcal}',
                        style: theme.textTheme.titleSmall,
                      ),
                    ],
                  ),
                  const SizedBox(height: Gap.xs),
                  Text(
                    context.watch<AdaptiveState>().result?.ready == true
                        ? S.t('adaptiveLocked')
                        : S.t('adaptiveNotReadyGoals'),
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ],
            ),
          ),
          SectionHeader(S.dailyGoals),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (settings.settings.adaptiveEnabled)
                  Row(
                    children: [
                      Expanded(
                        child: _readOnly(
                          S.calorieGoal,
                          '${fmtInt(settings.settings.calorieGoal)} '
                          '${S.kcal}',
                        ),
                      ),
                      const SizedBox(width: Gap.m),
                      Expanded(
                        child: _readOnly(
                          S.t('restDayGoal'),
                          '${fmtInt(settings.settings.restCalorieGoal)} '
                          '${S.kcal}',
                        ),
                      ),
                    ],
                  )
                else
                  _two(
                    _num(_cal, S.calorieGoal),
                    _num(_restCal, S.t('restDayGoal')),
                  ),
                const SizedBox(height: Gap.s),
                Text(S.t('trainingGoalNote'), style: theme.textTheme.bodySmall),
                const SizedBox(height: Gap.l),
                Text(
                  S.t('trainingDaysLabel'),
                  style: theme.textTheme.titleSmall,
                ),
                const SizedBox(height: Gap.s),
                Wrap(
                  spacing: Gap.s,
                  runSpacing: Gap.s,
                  children: [
                    for (final d in const [6, 7, 1, 2, 3, 4, 5])
                      FilterChip(
                        showCheckmark: false,
                        label: Text(S.t('wd$d')),
                        selected: settings.settings.trainingDays.contains(d),
                        onSelected: (on) {
                          final next = {...settings.settings.trainingDays};
                          on ? next.add(d) : next.remove(d);
                          if (next.isEmpty) return;
                          settings.save(
                            settings.settings.copyWith(trainingDays: next),
                          );
                        },
                      ),
                  ],
                ),
                const SizedBox(height: Gap.l),
                _two(_num(_pro, S.proteinGoal), _num(_carb, S.carbsGoal)),
                const SizedBox(height: Gap.m),
                _num(_fat, S.fatGoal),
              ],
            ),
          ),
          SectionHeader(S.geminiApiKey),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _key,
                  obscureText: true,
                  decoration: InputDecoration(labelText: S.geminiApiKey),
                ),
                const SizedBox(height: Gap.s),
                Text(S.geminiApiKeyHint, style: theme.textTheme.bodySmall),
                if (VisionService.keyHadStrayCharacters(_key.text)) ...[
                  const SizedBox(height: Gap.s),
                  Text(
                    S.errKeyCharsBody,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                ],
                const SizedBox(height: Gap.s),
                Row(
                  children: [
                    OutlinedButton.icon(
                      onPressed: _keyBusy ? null : _testKey,
                      icon: const Icon(Icons.wifi_tethering, size: 18),
                      label: Text(_keyBusy ? S.testKeyBusy : S.testKey),
                    ),
                  ],
                ),
                if (_keyResult != null) ...[
                  const SizedBox(height: Gap.s),
                  Text(
                    _keyResult!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: _keyResult == S.testKeyOk
                          ? theme.colorScheme.primary
                          : theme.colorScheme.error,
                    ),
                  ),
                ],
                const SizedBox(height: Gap.l),
                TextField(
                  controller: _models,
                  decoration: InputDecoration(labelText: S.visionModel),
                ),
                const SizedBox(height: Gap.s),
                Text(S.visionModelHint, style: theme.textTheme.bodySmall),
                const SizedBox(height: Gap.xs),
                Text(
                  '${S.visionModelDefault}: ${VisionService.defaultModels.join(', ')}',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: Gap.l),
                TextField(
                  controller: _groq,
                  obscureText: true,
                  decoration: InputDecoration(labelText: S.groqApiKey),
                ),
                const SizedBox(height: Gap.s),
                Text(S.groqApiKeyHint, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
          const SizedBox(height: Gap.xl),
          FilledButton(onPressed: _save, child: Text(S.save)),
          SectionHeader(S.about),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Gap.xs),
            child: Text(S.aboutBody, style: theme.textTheme.bodySmall),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(Gap.xs, Gap.s, Gap.xs, Gap.xl),
            child: Text(S.guideCredit, style: theme.textTheme.bodySmall),
          ),
        ],
      ),
    );
  }
}
