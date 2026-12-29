import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sahha/data/arnold_program.dart';
import 'package:sahha/data/home_program.dart';
import 'package:sahha/data/models.dart';
import 'package:sahha/data/seed_data.dart';

void main() {
  exerciseModelTests();
  test('every guide entry matches a library exercise and has its photos', () {
    // The photos ship with the app; a bare checkout without them skips the
    // file check instead of failing it.
    final hasMedia = Directory('assets/exercise_media').existsSync();
    final db = jsonDecode(
      File('assets/exercise_db.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final names = {
      for (final e in SeedData.defaultExercises) e.nameEn,
      for (final e in ArnoldProgram.extraExercises) e.nameEn,
      for (final e in HomeProgram.exercises) e.nameEn,
    };
    expect(db.length, greaterThan(50));
    for (final entry in db.entries) {
      expect(names, contains(entry.key));
      final v = entry.value as Map<String, dynamic>;
      if (!hasMedia) continue;
      for (var i = 0; i < (v['images'] as int); i++) {
        expect(
          File('assets/exercise_media/${v['id']}_$i.jpg').existsSync(),
          isTrue,
        );
      }
    }
  });
}

void exerciseModelTests() {
  test('joined rows use exercise_id, and renames keep the guide key', () {
    final e = Exercise.fromMap({
      'id': 99, // a set row id in a join
      'exercise_id': 7,
      'name_en': 'My press',
      'name_ar': 'ضغطي',
      'muscle_group': 'صدر',
      'is_custom': 0,
      'seed_key': 'Incline dumbbell press',
      'secondary': 'كتف,ترايسبس',
      'notes': 'a\nb',
    });
    expect(e.id, 7);
    expect(e.guideKey, 'Incline dumbbell press');
    expect(e.secondary, ['كتف', 'ترايسبس']);
    expect(Exercise.fromMap(e.toMap()).notes, 'a\nb');
  });
}
