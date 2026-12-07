import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../l10n/app_strings.dart';
import '../state/app_state.dart';

/// Pushes today's numbers to the Android home-screen widget.
///
/// The widget itself is native (RemoteViews); this only hands it the values and
/// the labels in the app's current language, then asks it to redraw.
class WidgetBridge {
  WidgetBridge._();

  static const MethodChannel _channel = MethodChannel('dev.sahha.sahha/widget');
  static String _last = '';

  static Future<void> ready() async {
    try {
      await _channel.invokeMethod('ready');
    } catch (_) {}
  }

  static Future<void> sync(BuildContext context) async {
    final food = context.read<FoodState>();
    final goals = context.read<SettingsState>().settings;
    final now = DateTime.now();
    final goal = goals.calorieGoalFor(now).round();
    final payload = <String, Object>{
      'appName': S.appName,
      'leftLabel': S.t('caloriesLeft'),
      'kcalLabel': S.kcal,
      'proteinLabel': S.protein,
      'carbsLabel': S.carbs,
      'fatLabel': S.fat,
      'addMeal': S.t('widgetAddMeal'),
      'workout': S.t('widgetStartWorkout'),
      'left': goal - food.calories.round(),
      'eaten': food.calories.round(),
      'goal': goal,
      'protein': food.protein.round(),
      'proteinGoal': goals.proteinGoal.round(),
      'carbs': food.carbs.round(),
      'carbsGoal': goals.carbsGoal.round(),
      'fat': food.fat.round(),
      'fatGoal': goals.fatGoal.round(),
    };
    final signature = payload.values.join('|');
    if (signature == _last) return;
    _last = signature;
    try {
      await _channel.invokeMethod('update', payload);
    } catch (_) {}
  }
}

/// Keeps the widget in step with the app: any change to food or goals pushes a
/// fresh copy, and so does coming back to the app.
class WidgetSync extends StatefulWidget {
  const WidgetSync({super.key, required this.child});

  final Widget child;

  @override
  State<WidgetSync> createState() => _WidgetSyncState();
}

class _WidgetSyncState extends State<WidgetSync> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetBridge.ready();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _push();
  }

  void _push() {
    if (!mounted) return;
    WidgetBridge.sync(context);
  }

  @override
  Widget build(BuildContext context) {
    context.watch<FoodState>();
    context.watch<SettingsState>();
    WidgetsBinding.instance.addPostFrameCallback((_) => _push());
    return widget.child;
  }
}
