import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../../data/seed_data.dart';
import '../../l10n/app_strings.dart';
import '../../l10n/labels.dart';
import 'meal_form_screen.dart';

class DishPickerScreen extends StatefulWidget {
  const DishPickerScreen({super.key});

  @override
  State<DishPickerScreen> createState() => _DishPickerScreenState();
}

class _DishPickerScreenState extends State<DishPickerScreen> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final q = _q.trim().toLowerCase();
    final dishes = SeedData.egyptianDishes
        .where((Dish d) =>
            q.isEmpty ||
            d.nameAr.contains(q) ||
            d.nameEn.toLowerCase().contains(q))
        .toList();
    return Scaffold(
      appBar: AppBar(title: Text(S.pickDish)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              decoration: InputDecoration(
                  prefixIcon: Icon(Icons.search), hintText: S.search),
              onChanged: (v) => setState(() => _q = v),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: dishes.length,
              itemBuilder: (context, i) {
                final d = dishes[i];
                return ListTile(
                  title: Text(dishName(d)),
                  subtitle: Text('${dishServing(d)} · ${d.calories.round()} ${S.kcal}'),
                  trailing: Text('${d.protein.round()} ${S.grams}'),
                  onTap: () => Navigator.of(context).pushReplacement(
                    MaterialPageRoute<void>(
                      builder: (_) => MealFormScreen(
                        estimate: MealEstimate(
                          name: dishName(d),
                          calories: d.calories,
                          protein: d.protein,
                          carbs: d.carbs,
                          fat: d.fat,
                        ),
                        source: 'dish',
                        servingLabel: dishServing(d),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
