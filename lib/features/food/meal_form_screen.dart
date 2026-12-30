import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/date_utils.dart';
import '../../data/food_cache.dart';
import '../../data/food_units.dart';
import '../../data/models.dart';
import '../../l10n/app_strings.dart';
import '../../services/food_lookup.dart';
import '../../services/vision_service.dart';
import '../../state/app_state.dart';
import '../../theme.dart';
import '../../widgets/common.dart';

/// Editable form used for manual entry, dish picks and scan results.
///
/// In manual mode (no [estimate]) the user types only the food name and the
/// grams and the app fills in the nutrition from the phone cache or the
/// Gemini model. Every value stays editable, and with no key or no network
/// the fields can simply be typed.
class MealFormScreen extends StatefulWidget {
  const MealFormScreen({
    super.key,
    this.estimate,
    this.photoPath,
    this.source = 'manual',
    this.lookupService,
    this.servingLabel,
    this.initialFood,
  });

  final MealEstimate? estimate;
  final String? photoPath;
  final String source;

  /// Injected in tests; defaults to the real service.
  final FoodLookupService? lookupService;

  /// Name of one portion for dish picks (for example "medium plate").
  final String? servingLabel;

  /// Values already known before the form opens (a scanned barcode product),
  /// with grams as the unit.
  final FoodPer? initialFood;

  @override
  State<MealFormScreen> createState() => _MealFormScreenState();
}

class _MealFormScreenState extends State<MealFormScreen> {
  late final TextEditingController _name;
  late final TextEditingController _qtyC;
  late final TextEditingController _cal;
  late final TextEditingController _pro;
  late final TextEditingController _carb;
  late final TextEditingController _fat;

  FoodLookupService? _service;
  List<FoodPer> _saved = [];
  FoodPer? _per;
  FoodUnit _unit = FoodUnit.gram;
  bool _unitTouched = false;
  bool _fromCache = false;
  bool _edited = false;
  bool _busy = false;
  bool _addToMy = false;
  String? _error;
  String? _errorDetails;
  String? _providerNote;

  bool get _lookupMode => widget.estimate == null;

  /// Calories as whole numbers, grams with one decimal under 10.
  String _fmt(double? v) {
    if (v == null || v == 0) return '';
    if (v >= 10) return v.round().toString();
    final t = v.toStringAsFixed(1);
    return t.endsWith('.0') ? t.substring(0, t.length - 2) : t;
  }

  String _qtyText(double v) =>
      v == v.roundToDouble() ? v.round().toString() : v.toStringAsFixed(1);

  @override
  void initState() {
    super.initState();
    final e = widget.estimate;
    // A tapped food, a barcode or a scan carries its own name; the form used
    // to ignore it and open with an empty name box.
    _name = TextEditingController(
      text: e?.name ?? widget.initialFood?.name ?? '',
    );
    _qtyC = TextEditingController(text: widget.estimate != null ? '1' : '');
    _cal = TextEditingController(text: _fmt(e?.calories));
    _pro = TextEditingController(text: _fmt(e?.protein));
    _carb = TextEditingController(text: _fmt(e?.carbs));
    _fat = TextEditingController(text: _fmt(e?.fat));
    final known = widget.initialFood;
    if (known != null) {
      _unit = known.unit;
      _unitTouched = true;
      _per = known;
      _fromCache = true;
      _qtyC.text = _qtyText(known.unit.base);
      _apply(known, known.unit.base);
    }
    if (_lookupMode) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadSaved());
    }
  }

  FoodLookupService get _svc {
    return _service ??=
        widget.lookupService ??
        () {
          final settings = context.read<SettingsState>().settings;
          return FoodLookupService(
            apiKey: settings.geminiApiKey,
            models: VisionService.parseModels(settings.visionModels),
            groqApiKey: settings.groqApiKey,
          );
        }();
  }

  Future<void> _loadSaved() async {
    try {
      final saved = await _svc.savedFoods();
      if (mounted) setState(() => _saved = saved);
    } catch (_) {}
  }

  @override
  void dispose() {
    _name.dispose();
    _qtyC.dispose();
    _cal.dispose();
    _pro.dispose();
    _carb.dispose();
    _fat.dispose();
    super.dispose();
  }

  double get _qty => parseNum(_qtyC.text);

  void _apply(FoodPer food, double qty) {
    final v = food.scaled(qty);
    _cal.text = v.calories == 0 ? '' : v.calories.round().toString();
    _pro.text = _fmt(v.protein);
    _carb.text = _fmt(v.carbs);
    _fat.text = _fmt(v.fat);
  }

  /// Dish and scan forms: one portion is the estimate, the amount multiplies it.
  void _applyPortions(double qty) {
    final e = widget.estimate;
    if (e == null) return;
    _cal.text = e.calories * qty == 0
        ? ''
        : (e.calories * qty).round().toString();
    _pro.text = _fmt(e.protein * qty);
    _carb.text = _fmt(e.carbs * qty);
    _fat.text = _fmt(e.fat * qty);
  }

  void _onQtyChanged(String _) {
    if (_edited || _qty <= 0) return;
    final f = _per;
    if (_lookupMode) {
      if (f != null) setState(() => _apply(f, _qty));
    } else {
      setState(() => _applyPortions(_qty));
    }
  }

  /// Starting unit for a typed name: remembered choice, else a guess from the
  /// name. Never overrides a unit the user picked.
  Future<void> _suggestUnit(String name) async {
    if (_unitTouched || name.trim().isEmpty) return;
    FoodUnit unit;
    try {
      unit = await _svc.suggestUnit(name);
    } catch (_) {
      unit = FoodUnit.suggest(name);
    }
    if (!mounted || _unitTouched || unit == _unit) return;
    setState(() {
      _unit = unit;
      _per = null;
      if (_qty <= 0 && !unit.isMeasure) _qtyC.text = '1';
    });
  }

  void _pickUnit(FoodUnit unit) {
    if (unit == _unit) return;
    setState(() {
      _unit = unit;
      _unitTouched = true;
      _per = null;
      _error = null;
      if (_qty <= 0 && !unit.isMeasure) _qtyC.text = '1';
    });
  }

  Future<void> _lookup() async {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    if (_qty <= 0) {
      setState(() => _error = S.enterGrams);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _errorDetails = null;
    });
    try {
      final result = await _svc.lookup(name, _unit);
      if (!mounted) return;
      setState(() {
        _providerNote = result.note;
        _per = result.food;
        _fromCache = result.fromCache;
        _edited = false;
        _apply(result.food, _qty);
      });
    } on ScanException catch (e) {
      if (!mounted) return;
      NetworkVerdict? verdict;
      if (e.kind == ScanErrorKind.network) {
        verdict = (await _svc.reachability()).verdict;
      }
      if (!mounted) return;
      setState(() {
        _error = lookupErrorText(e, verdict: verdict);
        // Keep the technical line so a failed lookup names what actually
        // broke instead of blaming the connection.
        _errorDetails = e.details;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = S.lookupFailedManual;
        _errorDetails = '$e';
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _useSaved(FoodPer food) {
    setState(() {
      _name.text = food.name;
      _unit = food.unit;
      _unitTouched = true;
      if (_qty <= 0) _qtyC.text = _qtyText(food.unit.base);
      _per = food;
      _fromCache = true;
      _edited = false;
      _error = null;
      _apply(food, _qty);
    });
  }

  Future<void> _confirmRemove(FoodPer food) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text(S.removeFromMyFoods),
        content: Text(food.name),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d, false),
            child: Text(S.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(d, true),
            child: Text(S.delete),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await _svc.forget(food);
    await _loadSaved();
  }

  Future<void> _save() async {
    final food = context.read<FoodState>();
    final navigator = Navigator.of(context);
    final name = _name.text.trim();
    if (name.isEmpty) return;
    final qty = _qty;
    final cal = parseNum(_cal.text);
    final pro = parseNum(_pro.text);
    final carb = parseNum(_carb.text);
    final fat = parseNum(_fat.text);
    final label = _lookupMode
        ? (qty > 0 ? '$name · ${_qtyText(qty)} ${S.unitName(_unit.key)}' : name)
        : (qty > 0 && qty != 1 ? '$name × ${_qtyText(qty)}' : name);
    await food.add(
      MealEntry(
        date: dateKey(food.day),
        name: label,
        calories: cal,
        protein: pro,
        carbs: carb,
        fat: fat,
        photoPath: widget.photoPath,
        source: widget.source,
        createdAt: DateTime.now().toIso8601String(),
      ),
    );
    // Corrections and "my foods" go back into the phone cache, per unit.
    if (_lookupMode && qty > 0 && cal > 0) {
      try {
        await _svc.rememberUnit(name, _unit);
        if (_addToMy || _edited) {
          await _svc.remember(
            FoodPer.fromPortion(
              name: name,
              qty: qty,
              unit: _unit,
              calories: cal,
              protein: pro,
              carbs: carb,
              fat: fat,
              gramsPerUnit: _per?.gramsPerUnit,
              isSaved: _addToMy,
            ),
          );
        }
      } catch (_) {}
    }
    navigator.pop();
  }

  Widget _field(
    TextEditingController c,
    String label, {
    bool number = true,
    ValueChanged<String>? onChanged,
    String? suffix,
  }) => TextField(
    controller: c,
    onChanged: onChanged,
    keyboardType: number
        ? const TextInputType.numberWithOptions(decimal: true)
        : TextInputType.text,
    decoration: InputDecoration(labelText: label, suffixText: suffix),
  );

  Widget _macro(TextEditingController c, String label, {String? suffix}) =>
      _field(
        c,
        label,
        suffix: suffix,
        onChanged: (_) => setState(() => _edited = true),
      );

  Widget _statusNote(ThemeData theme) {
    final scheme = theme.colorScheme;
    final f = _per;
    if (_error != null) {
      return Container(
        padding: const EdgeInsets.all(Gap.m),
        decoration: BoxDecoration(
          color: scheme.errorContainer.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(Gap.m),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.info_outline, size: 18, color: scheme.error),
            const SizedBox(width: Gap.s),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_error!, style: theme.textTheme.bodySmall),
                  if (_errorDetails != null &&
                      _errorDetails!.trim().isNotEmpty) ...[
                    const SizedBox(height: Gap.xs),
                    Text(
                      _errorDetails!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      );
    }
    if (_providerNote != null) {
      return Text(
        _providerNote!,
        style: theme.textTheme.bodySmall?.copyWith(
          color: scheme.onSurfaceVariant,
          fontSize: 11,
        ),
      );
    }
    if (f == null) {
      return Text(
        S.lookupHint,
        style: theme.textTheme.bodySmall?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
      );
    }
    String n(double v) => _fmt(v).isEmpty ? '0' : _fmt(v);
    final baseText = f.unit.isMeasure
        ? '${f.unit.base.round()} ${S.unitName(f.unit.key)}'
        : '1 ${S.unitName(f.unit.key)}';
    String? gramNote;
    final total = f.gramsFor(_qty > 0 ? _qty : f.unit.base);
    if (f.unit != FoodUnit.gram && f.gramsPerUnit != null) {
      final one = f.unit == FoodUnit.ml
          ? ''
          : '1 ${S.unitName(f.unit.key)} ≈ ${_qtyText(f.gramsPerUnit!)} ${S.grams}';
      final all = (total != null && _qty > 0)
          ? '${_qtyText(_qty)} ${S.unitName(f.unit.key)} ≈ ${_qtyText(total)} ${S.grams}'
          : '';
      gramNote = [one, all].where((t) => t.isNotEmpty).join(' · ');
    }
    final isEstimate = f.source == 'ai';
    return Container(
      padding: const EdgeInsets.all(Gap.m),
      decoration: BoxDecoration(
        color: scheme.primaryContainer.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(Gap.m),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: Gap.s,
            runSpacing: Gap.xs,
            children: [
              if (isEstimate)
                Chip(
                  label: Text(S.estimateBadge),
                  visualDensity: VisualDensity.compact,
                  side: BorderSide.none,
                  backgroundColor: scheme.tertiaryContainer,
                ),
              if (_fromCache)
                Chip(
                  avatar: const Icon(Icons.phone_android, size: 14),
                  label: Text(S.fromPhone),
                  visualDensity: VisualDensity.compact,
                  side: BorderSide.none,
                ),
            ],
          ),
          const SizedBox(height: Gap.xs),
          Text(
            '${S.perUnitNote} $baseText: ${n(f.calories)} ${S.kcal} · ${S.protein} ${n(f.protein)} · ${S.carbs} ${n(f.carbs)} · ${S.fat} ${n(f.fat)}',
            style: theme.textTheme.bodySmall,
          ),
          if (gramNote != null && gramNote.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(gramNote, style: theme.textTheme.bodySmall),
            ),
          if (isEstimate)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                S.lookupEstimateNote,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(S.addMeal)),
      body: ListView(
        padding: const EdgeInsets.all(Gap.l),
        children: [
          if (widget.estimate != null && widget.source != 'manual')
            Padding(
              padding: const EdgeInsets.only(bottom: Gap.m),
              child: Text(S.estimateNote),
            ),
          if (widget.initialFood != null)
            Padding(
              padding: const EdgeInsets.only(bottom: Gap.m),
              child: Row(
                children: [
                  Icon(
                    Icons.qr_code_2,
                    size: 16,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: Gap.s),
                  Expanded(
                    child: Text(
                      S.t('barcodeFoundFrom'),
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _field(
                  _name,
                  S.mealName,
                  number: false,
                  onChanged: _lookupMode ? _suggestUnit : null,
                ),
                if (!_lookupMode && widget.estimate != null) ...[
                  const SizedBox(height: Gap.m),
                  _field(_qtyC, S.portionsLabel, onChanged: _onQtyChanged),
                  Padding(
                    padding: const EdgeInsets.only(top: Gap.xs),
                    child: Text(
                      '1 = ${widget.servingLabel ?? S.unitName('serving')}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
                if (_lookupMode) ...[
                  const SizedBox(height: Gap.m),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 5,
                        child: _field(
                          _qtyC,
                          S.amountLabel,
                          onChanged: _onQtyChanged,
                        ),
                      ),
                      const SizedBox(width: Gap.m),
                      Expanded(
                        flex: 6,
                        child: DropdownButtonFormField<FoodUnit>(
                          key: ValueKey(_unit),
                          initialValue: _unit,
                          isExpanded: true,
                          decoration: InputDecoration(labelText: S.unitText),
                          items: [
                            for (final u in FoodUnit.values)
                              DropdownMenuItem(
                                value: u,
                                child: Text(S.unitName(u.key)),
                              ),
                          ],
                          onChanged: (u) {
                            if (u != null) _pickUnit(u);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: Gap.m),
                  FilledButton.icon(
                    onPressed: _busy ? null : _lookup,
                    icon: _busy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.auto_awesome),
                    label: Text(_busy ? S.lookingUp : S.fillAuto),
                  ),
                  const SizedBox(height: Gap.m),
                  _statusNote(theme),
                ],
              ],
            ),
          ),
          if (_lookupMode && _saved.isNotEmpty) ...[
            const SizedBox(height: Gap.l),
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(S.myFoods, style: theme.textTheme.titleSmall),
                  const SizedBox(height: 2),
                  Text(
                    S.myFoodsHint,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: Gap.m),
                  Wrap(
                    spacing: Gap.s,
                    runSpacing: Gap.s,
                    children: [
                      for (final f in _saved)
                        GestureDetector(
                          onLongPress: () => _confirmRemove(f),
                          child: ActionChip(
                            label: Text(
                              f.unit == FoodUnit.gram
                                  ? f.name
                                  : '${f.name} · ${S.unitName(f.unit.key)}',
                            ),
                            onPressed: () => _useSaved(f),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: Gap.l),
          SectionCard(
            child: Column(
              children: [
                _macro(_cal, S.kcal),
                const SizedBox(height: Gap.m),
                Row(
                  children: [
                    Expanded(child: _macro(_pro, S.protein, suffix: S.grams)),
                    const SizedBox(width: Gap.m),
                    Expanded(child: _macro(_carb, S.carbs, suffix: S.grams)),
                    const SizedBox(width: Gap.m),
                    Expanded(child: _macro(_fat, S.fat, suffix: S.grams)),
                  ],
                ),
                if (_lookupMode)
                  Padding(
                    padding: const EdgeInsets.only(top: Gap.s),
                    child: Row(
                      children: [
                        Expanded(child: Text(S.addToMyFoods)),
                        Switch(
                          value: _addToMy,
                          onChanged: (v) => setState(() => _addToMy = v),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: Gap.l),
          FilledButton(onPressed: _save, child: Text(S.save)),
        ],
      ),
    );
  }
}

/// The line the user reads when a lookup fails. A key with a hidden
/// character dies as a header error, which the network layer reports as a
/// connection failure, so it is named for what it is.
String lookupErrorText(ScanException e, {NetworkVerdict? verdict}) {
  if (e.kind == ScanErrorKind.network && verdict != null) {
    final title = switch (verdict) {
      NetworkVerdict.offline => S.errOffline,
      NetworkVerdict.apiUnreachable => S.errApiBlocked,
      NetworkVerdict.ok => S.errAborted,
    };
    return '$title. ${S.lookupFailedManual}';
  }
  final cause = (e.cause ?? '').toLowerCase();
  final keyTrouble =
      e.kind == ScanErrorKind.noKey ||
      e.kind == ScanErrorKind.invalidKey ||
      cause.contains('header') ||
      cause.contains('header field value');
  final title = keyTrouble ? S.errKeyChars : _errTitle(e.kind);
  return '$title. ${S.lookupFailedManual}';
}

String _errTitle(ScanErrorKind kind) => switch (kind) {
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
