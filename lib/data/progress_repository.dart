import 'database_helper.dart';

/// One progress photo: a file on the phone plus the day it was taken.
class ProgressPhoto {
  const ProgressPhoto({
    this.id,
    required this.date,
    required this.path,
    this.note = '',
  });

  final int? id;
  final String date;
  final String path;
  final String note;

  Map<String, Object?> toMap() => {
    'id': id,
    'date': date,
    'path': path,
    'note': note,
  };

  factory ProgressPhoto.fromMap(Map<String, Object?> m) => ProgressPhoto(
    id: m['id'] as int?,
    date: m['date'] as String,
    path: m['path'] as String,
    note: (m['note'] as String?) ?? '',
  );
}

/// One tape-measurement entry. Any of the four can be left empty.
class Measurement {
  const Measurement({
    this.id,
    required this.date,
    this.waist,
    this.chest,
    this.arm,
    this.thigh,
  });

  final int? id;
  final String date;
  final double? waist;
  final double? chest;
  final double? arm;
  final double? thigh;

  bool get isEmpty =>
      waist == null && chest == null && arm == null && thigh == null;

  Map<String, Object?> toMap() => {
    'id': id,
    'date': date,
    'waist': waist,
    'chest': chest,
    'arm': arm,
    'thigh': thigh,
  };

  factory Measurement.fromMap(Map<String, Object?> m) => Measurement(
    id: m['id'] as int?,
    date: m['date'] as String,
    waist: (m['waist'] as num?)?.toDouble(),
    chest: (m['chest'] as num?)?.toDouble(),
    arm: (m['arm'] as num?)?.toDouble(),
    thigh: (m['thigh'] as num?)?.toDouble(),
  );
}

class ProgressRepository {
  Future<List<ProgressPhoto>> photos() async {
    final database = await DatabaseHelper.instance.db;
    final rows = await database.query(
      'progress_photos',
      orderBy: 'date DESC, id DESC',
    );
    return rows.map(ProgressPhoto.fromMap).toList();
  }

  Future<int> addPhoto(ProgressPhoto photo) async {
    final database = await DatabaseHelper.instance.db;
    return database.insert('progress_photos', photo.toMap()..remove('id'));
  }

  Future<void> deletePhoto(int id) async {
    final database = await DatabaseHelper.instance.db;
    await database.delete('progress_photos', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Measurement>> measurements() async {
    final database = await DatabaseHelper.instance.db;
    final rows = await database.query(
      'measurements',
      orderBy: 'date DESC, id DESC',
    );
    return rows.map(Measurement.fromMap).toList();
  }

  Future<int> addMeasurement(Measurement m) async {
    final database = await DatabaseHelper.instance.db;
    return database.insert('measurements', m.toMap()..remove('id'));
  }
}
