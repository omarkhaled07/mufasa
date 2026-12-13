import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../data/date_utils.dart';
import '../../data/models.dart';
import '../../l10n/app_strings.dart';
import '../../services/app_nav.dart';
import '../../state/app_state.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import 'barcode_screen.dart';
import 'dish_picker_screen.dart';
import 'meal_form_screen.dart';
import 'scan_screen.dart';

class FoodScreen extends StatefulWidget {
  const FoodScreen({super.key});

  @override
  State<FoodScreen> createState() => _FoodScreenState();
}

class _FoodScreenState extends State<FoodScreen> {
  @override
  void initState() {
    super.initState();
    AppNav.addMeal.addListener(_onWidgetAddMeal);
    // Android can kill the app while the camera is open. image_picker keeps the
    // photo, so pick it up on the next start instead of losing it.
    WidgetsBinding.instance.addPostFrameCallback((_) => _recoverLostPhoto());
  }

  @override
  void dispose() {
    AppNav.addMeal.removeListener(_onWidgetAddMeal);
    super.dispose();
  }

  /// The home-screen widget's "add meal" button lands straight in this sheet.
  void _onWidgetAddMeal() {
    if (mounted) _showAddSheet();
  }

  Future<void> _recoverLostPhoto() async {
    try {
      final lost = await ImagePicker().retrieveLostData();
      if (lost.isEmpty || !mounted) return;
      final file = lost.file;
      if (file != null) {
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => ScanScreen(imagePath: file.path),
          ),
        );
      } else {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(S.photoLost)));
      }
    } catch (_) {
      // Not supported on this platform: nothing to recover.
    }
  }

  Future<void> _pick(ImageSource source) async {
    final navigator = Navigator.of(context);
    final XFile? picked = await ImagePicker().pickImage(
      source: source,
      maxWidth: 1280,
      imageQuality: 80,
    );
    if (picked == null) return;
    await navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => ScanScreen(imagePath: picked.path),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final food = context.watch<FoodState>();
    final theme = Theme.of(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Gap.l, Gap.s, Gap.l, 96),
        children: [
          _dayStrip(context, food),
          const SizedBox(height: Gap.m),
          Container(
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: theme.colorScheme.outlineVariant),
            ),
            child: Row(
              children: [
                IconButton(
                  icon: Icon(rtl ? Icons.chevron_right : Icons.chevron_left),
                  onPressed: () => food.shiftDay(-1),
                ),
                Expanded(
                  child: Center(
                    child: Text(
                      food.isToday ? S.today : dateKey(food.day),
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                ),
                IconButton(
                  icon: Icon(rtl ? Icons.chevron_left : Icons.chevron_right),
                  onPressed: food.isToday ? null : () => food.shiftDay(1),
                ),
              ],
            ),
          ),
          const SizedBox(height: Gap.s),
          SectionCard(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _total(context, '${food.calories.round()}', S.kcal),
                _total(context, '${food.protein.round()}', S.protein),
                _total(context, '${food.carbs.round()}', S.carbs),
                _total(context, '${food.fat.round()}', S.fat),
              ],
            ),
          ),
          if (food.frequent.isNotEmpty) ...[
            const SizedBox(height: Gap.l),
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(S.frequentFoods, style: theme.textTheme.titleSmall),
                  const SizedBox(height: 2),
                  Text(
                    S.frequentFoodsHint,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: Gap.m),
                  Wrap(
                    spacing: Gap.s,
                    runSpacing: Gap.s,
                    children: [
                      for (final f in food.frequent)
                        ActionChip(
                          label: Text(f.name),
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => MealFormScreen(
                                initialFood: f,
                                source: 'quick',
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: Gap.l),
          if (food.meals.isEmpty)
            EmptyState(icon: Icons.restaurant_outlined, text: S.noMealsYet),
          for (final MealEntry m in food.meals)
            Padding(
              padding: const EdgeInsets.only(bottom: Gap.s),
              child: Dismissible(
                key: ValueKey('meal-${m.id}'),
                onDismissed: (_) => food.remove(m.id!),
                background: Container(
                  decoration: BoxDecoration(
                    color: theme.colorScheme.errorContainer,
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
                child: Card(
                  child: ListTile(
                    leading:
                        m.photoPath != null && File(m.photoPath!).existsSync()
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.file(
                              File(m.photoPath!),
                              width: 48,
                              height: 48,
                              fit: BoxFit.cover,
                            ),
                          )
                        : Icon(
                            Icons.restaurant_outlined,
                            color: theme.colorScheme.primary,
                          ),
                    title: Text(m.name),
                    subtitle: Text(
                      '${S.protein} ${m.protein.round()} · ${S.carbs} ${m.carbs.round()} · ${S.fat} ${m.fat.round()}',
                      style: theme.textTheme.bodySmall,
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${m.calories.round()} ${S.kcal}',
                          style: theme.textTheme.titleSmall,
                        ),
                        const SizedBox(width: 4),
                        IconButton(
                          icon: const Icon(Icons.replay, size: 20),
                          visualDensity: VisualDensity.compact,
                          tooltip: S.repeatMeal,
                          onPressed: () => _repeatMeal(context, food, m),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddSheet,
        icon: const Icon(Icons.add),
        label: Text(S.addMeal),
      ),
    );
  }

  /// Last 14 days: tap to jump. Dumbbell = trained that day, colour = calories
  /// against that day's goal (training or rest).
  Widget _dayStrip(BuildContext context, FoodState food) {
    final settings = context.watch<SettingsState>().settings;
    final gym = context.watch<GymState>();
    final theme = Theme.of(context);
    return SizedBox(
      height: 68,
      child: ListView(
        scrollDirection: Axis.horizontal,
        reverse: true,
        children: [
          for (final d in food.last14.reversed)
            Builder(
              builder: (context) {
                final date = DateTime.parse(d.date);
                final goal = settings.calorieGoalFor(date);
                final selected = d.date == dateKey(food.day);
                final trained = gym.workoutDates.contains(d.date);
                Color? dot;
                if (d.calories > 0) {
                  dot = d.calories <= goal * 1.1 && d.calories >= goal * 0.8
                      ? const Color(0xFFAE7420)
                      : const Color(0xFFB4655A);
                }
                return InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => food.setDay(date),
                  child: Container(
                    width: 46,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: selected
                          ? theme.colorScheme.primaryContainer
                          : theme.colorScheme.surfaceContainerLow,
                      border: Border.all(
                        color: selected
                            ? theme.colorScheme.primary.withValues(alpha: 0.5)
                            : theme.colorScheme.outlineVariant,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          S.t('wd${date.weekday}'),
                          style: theme.textTheme.labelSmall,
                          maxLines: 1,
                          overflow: TextOverflow.clip,
                        ),
                        Text('${date.day}', style: theme.textTheme.titleSmall),
                        SizedBox(
                          height: 18,
                          child: trained
                              ? const Icon(Icons.fitness_center, size: 14)
                              : (dot == null
                                    ? const SizedBox.shrink()
                                    : Icon(Icons.circle, size: 8, color: dot)),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _total(BuildContext context, String value, String label) => Column(
    children: [
      NumText(value, style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 2),
      Text(label, style: Theme.of(context).textTheme.bodySmall),
    ],
  );

  /// Copies a meal into the day on screen, with an undo in case of a mistap.
  Future<void> _repeatMeal(
    BuildContext context,
    FoodState food,
    MealEntry meal,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final id = await food.repeat(meal);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(S.repeatMealDone),
        action: SnackBarAction(label: S.undo, onPressed: () => food.remove(id)),
      ),
    );
  }

  void _showAddSheet() {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: Text(S.addByCamera),
              onTap: () {
                Navigator.pop(sheetContext);
                _pick(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: Text(S.addFromGallery),
              onTap: () {
                Navigator.pop(sheetContext);
                _pick(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.qr_code_scanner),
              title: Text(S.t('addByBarcode')),
              onTap: () {
                Navigator.pop(sheetContext);
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const BarcodeScreen(),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.rice_bowl),
              title: Text(S.addEgyptianDish),
              onTap: () {
                Navigator.pop(sheetContext);
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const DishPickerScreen(),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.edit),
              title: Text(S.addManual),
              onTap: () {
                Navigator.pop(sheetContext);
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const MealFormScreen(),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
