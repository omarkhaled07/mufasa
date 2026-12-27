import 'package:sqflite/sqflite.dart' show ConflictAlgorithm;

import 'database_helper.dart';
import 'shift.dart';

/// Which shift each date has, and which meal he swapped in for each slot.
///
/// One row per date, written on its own: changing a day never touches another
/// day's row.
class ShiftRepository {
  Future<ShiftType?> shiftFor(String date) async {
    final db = await DatabaseHelper.instance.db;
    final rows = await db.query(
      'day_shifts',
      columns: ['shift'],
      where: 'date = ?',
      whereArgs: [date],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return ShiftTypeKey.parse(rows.first['shift'] as String?);
  }

  /// Every stored shift between two date keys, inclusive.
  Future<Map<String, ShiftType>> shiftsBetween(String from, String to) async {
    final db = await DatabaseHelper.instance.db;
    final rows = await db.query(
      'day_shifts',
      columns: ['date', 'shift'],
      where: 'date >= ? AND date <= ?',
      whereArgs: [from, to],
    );
    return {
      for (final r in rows)
        r['date'] as String: ShiftTypeKey.parse(r['shift'] as String?),
    };
  }

  /// Sets the shift for one date and leaves every other date alone.
  Future<void> setShift(String date, ShiftType shift) async {
    final db = await DatabaseHelper.instance.db;
    await db.insert('day_shifts', {
      'date': date,
      'shift': shift.key,
      'updated_at': DateTime.now().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> clearShift(String date) async {
    final db = await DatabaseHelper.instance.db;
    await db.delete('day_shifts', where: 'date = ?', whereArgs: [date]);
  }

  Future<Map<MealSlot, String>> choicesFor(String date) async {
    final db = await DatabaseHelper.instance.db;
    final rows = await db.query(
      'plan_choices',
      columns: ['slot', 'option_id'],
      where: 'date = ?',
      whereArgs: [date],
    );
    return {
      for (final r in rows)
        MealSlotKey.parse(r['slot'] as String?): r['option_id'] as String,
    };
  }

  /// Remembers the meal he picked for one slot of one date.
  Future<void> setChoice(String date, MealSlot slot, String optionId) async {
    final db = await DatabaseHelper.instance.db;
    await db.insert('plan_choices', {
      'date': date,
      'slot': slot.key,
      'option_id': optionId,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> clearChoices(String date) async {
    final db = await DatabaseHelper.instance.db;
    await db.delete('plan_choices', where: 'date = ?', whereArgs: [date]);
  }
}
