/// Shift mode: the day is built from that day's shift and anchored to waking,
/// not to midnight.
///
/// Everything here is pure: a date, a shift type and the shift settings go in,
/// a [DayTimeline] comes out. No database, no clock, so it can be tested.
library;

import 'dart:convert';

import 'date_utils.dart';

/// The four kinds of day Omar can pick for a date.
enum ShiftType { morning, evening, night, off }

extension ShiftTypeKey on ShiftType {
  /// Stored value. Never changes with the UI language.
  String get key => switch (this) {
    ShiftType.morning => 'morning',
    ShiftType.evening => 'evening',
    ShiftType.night => 'night',
    ShiftType.off => 'off',
  };

  bool get isWorkingShift => this != ShiftType.off;

  static ShiftType parse(String? raw) => switch (raw) {
    'morning' => ShiftType.morning,
    'evening' => ShiftType.evening,
    'night' => ShiftType.night,
    _ => ShiftType.off,
  };

  /// The three shifts in the order the picker shows them.
  static const List<ShiftType> working = [
    ShiftType.morning,
    ShiftType.evening,
    ShiftType.night,
  ];
}

/// When a shift starts and ends, and how the sleep around it is worked out.
///
/// Times are minutes after midnight of the shift's own start day. A shift that
/// crosses midnight (the night shift) is expressed as start 0, end 480: the
/// builder moves it to the right calendar day.
class ShiftTemplate {
  const ShiftTemplate({
    required this.startMin,
    required this.endMin,
    this.wakeLeadMin = 120,
    this.sleepAfterEndMin = 90,
  });

  final int startMin;
  final int endMin;

  /// He wakes this long before the shift starts, so the main meal lands before
  /// he leaves.
  final int wakeLeadMin;

  /// Sleep this long after the shift ends.
  final int sleepAfterEndMin;

  /// Length of the shift, handling a shift that ends after midnight.
  int get durationMin {
    final raw = endMin - startMin;
    return raw > 0 ? raw : raw + 1440;
  }

  ShiftTemplate copyWith({
    int? startMin,
    int? endMin,
    int? wakeLeadMin,
    int? sleepAfterEndMin,
  }) => ShiftTemplate(
    startMin: startMin ?? this.startMin,
    endMin: endMin ?? this.endMin,
    wakeLeadMin: wakeLeadMin ?? this.wakeLeadMin,
    sleepAfterEndMin: sleepAfterEndMin ?? this.sleepAfterEndMin,
  );

  Map<String, Object?> toJson() => {
    'start': startMin,
    'end': endMin,
    'wakeLead': wakeLeadMin,
    'sleepAfter': sleepAfterEndMin,
  };

  factory ShiftTemplate.fromJson(Map<String, Object?> j, ShiftTemplate fallback) {
    int read(String key, int def) {
      final v = j[key];
      return v is num ? v.round() : def;
    }

    return ShiftTemplate(
      startMin: read('start', fallback.startMin),
      endMin: read('end', fallback.endMin),
      wakeLeadMin: read('wakeLead', fallback.wakeLeadMin),
      sleepAfterEndMin: read('sleepAfter', fallback.sleepAfterEndMin),
    );
  }
}

/// Everything the shift engine needs, all of it editable in Settings.
class ShiftSettings {
  const ShiftSettings({
    this.morning = const ShiftTemplate(
      startMin: 8 * 60,
      endMin: 16 * 60,
      wakeLeadMin: 120,
      sleepAfterEndMin: 420,
    ),
    this.evening = const ShiftTemplate(
      startMin: 16 * 60,
      endMin: 24 * 60,
      wakeLeadMin: 120,
      sleepAfterEndMin: 90,
    ),
    this.night = const ShiftTemplate(
      startMin: 0,
      endMin: 8 * 60,
      wakeLeadMin: 120,
      sleepAfterEndMin: 90,
    ),
    this.offWakeMin = 8 * 60,
    this.offSleepMin = 23 * 60 + 30,
    this.shiftEnergyPercent = 5,
  });

  final ShiftTemplate morning;
  final ShiftTemplate evening;
  final ShiftTemplate night;

  /// A day off has no shift, so its wake and sleep are set directly.
  final int offWakeMin;
  final int offSleepMin;

  /// Shift days get this much on top of the app's own calorie target: he is up
  /// and moving through a shift rather than sitting at home. 0 turns it off.
  final int shiftEnergyPercent;

  static const ShiftSettings defaults = ShiftSettings();

  ShiftTemplate templateFor(ShiftType type) => switch (type) {
    ShiftType.morning => morning,
    ShiftType.evening => evening,
    ShiftType.night => night,
    ShiftType.off => const ShiftTemplate(startMin: 0, endMin: 0),
  };

  ShiftSettings copyWith({
    ShiftTemplate? morning,
    ShiftTemplate? evening,
    ShiftTemplate? night,
    int? offWakeMin,
    int? offSleepMin,
    int? shiftEnergyPercent,
  }) => ShiftSettings(
    morning: morning ?? this.morning,
    evening: evening ?? this.evening,
    night: night ?? this.night,
    offWakeMin: offWakeMin ?? this.offWakeMin,
    offSleepMin: offSleepMin ?? this.offSleepMin,
    shiftEnergyPercent: shiftEnergyPercent ?? this.shiftEnergyPercent,
  );

  Map<String, Object?> toJson() => {
    'morning': morning.toJson(),
    'evening': evening.toJson(),
    'night': night.toJson(),
    'offWake': offWakeMin,
    'offSleep': offSleepMin,
    'energy': shiftEnergyPercent,
  };

  factory ShiftSettings.fromJson(Map<String, Object?> j) {
    const d = ShiftSettings.defaults;
    Map<String, Object?> part(String key) {
      final v = j[key];
      return v is Map ? v.cast<String, Object?>() : <String, Object?>{};
    }

    int read(String key, int def) {
      final v = j[key];
      return v is num ? v.round() : def;
    }

    return ShiftSettings(
      morning: ShiftTemplate.fromJson(part('morning'), d.morning),
      evening: ShiftTemplate.fromJson(part('evening'), d.evening),
      night: ShiftTemplate.fromJson(part('night'), d.night),
      offWakeMin: read('offWake', d.offWakeMin),
      offSleepMin: read('offSleep', d.offSleepMin),
      shiftEnergyPercent: read('energy', d.shiftEnergyPercent),
    );
  }

  String encode() => jsonEncode(toJson());

  static ShiftSettings decode(String? raw) {
    if (raw == null || raw.trim().isEmpty) return defaults;
    try {
      final j = jsonDecode(raw);
      if (j is! Map) return defaults;
      return ShiftSettings.fromJson(j.cast<String, Object?>());
    } catch (_) {
      return defaults;
    }
  }
}

/// One meal slot of the day.
enum MealSlot { main, snack, light }

extension MealSlotKey on MealSlot {
  String get key => switch (this) {
    MealSlot.main => 'main',
    MealSlot.snack => 'snack',
    MealSlot.light => 'light',
  };

  static MealSlot parse(String? raw) => switch (raw) {
    'snack' => MealSlot.snack,
    'light' => MealSlot.light,
    _ => MealSlot.main,
  };

  static const List<MealSlot> order = [
    MealSlot.main,
    MealSlot.snack,
    MealSlot.light,
  ];
}

/// The time band a slot is eaten in.
class MealWindow {
  const MealWindow({required this.slot, required this.start, required this.end});

  final MealSlot slot;
  final DateTime start;
  final DateTime end;

  Duration get length => end.difference(start);
}

/// One day of shift mode: when he is awake, when he works, when he eats, when
/// he sleeps, and the calories the day is planned around.
class DayTimeline {
  const DayTimeline({
    required this.date,
    required this.shift,
    required this.wake,
    required this.sleep,
    required this.shiftStart,
    required this.shiftEnd,
    required this.caffeineCutoff,
    required this.windows,
    required this.baseKcal,
    required this.targetKcal,
  });

  /// The waking day, yyyy-MM-dd.
  final String date;
  final ShiftType shift;

  final DateTime wake;
  final DateTime sleep;

  /// Null on a day off.
  final DateTime? shiftStart;
  final DateTime? shiftEnd;

  /// Caffeine stops here: six hours before sleep.
  final DateTime caffeineCutoff;

  final List<MealWindow> windows;

  /// The app's own target for the day, before the shift adjustment.
  final double baseKcal;

  /// What the plan is built against.
  final double targetKcal;

  bool get isWorkingShift => shift.isWorkingShift;

  MealWindow windowFor(MealSlot slot) =>
      windows.firstWhere((w) => w.slot == slot);

  /// Latest time a large meal may end: two hours before sleep.
  DateTime get lastLargeMealEnd => sleep.subtract(const Duration(hours: 2));
}

/// Two hours: nothing large inside this window before sleep.
const Duration largeMealGap = Duration(hours: 2);

/// One hour: even the small meal before sleep finishes this early.
const Duration smallMealGap = Duration(hours: 1);

/// Caffeine stops this long before sleep.
const Duration caffeineGap = Duration(hours: 6);

DateTime _at(DateTime day, int minutes) =>
    DateTime(day.year, day.month, day.day).add(Duration(minutes: minutes));

/// Builds the day for [day] (its date part) when the shift is [shift].
///
/// [baseKcal] is the target the app already computed for that date; a shift day
/// adds [ShiftSettings.shiftEnergyPercent] on top of it.
DayTimeline buildDayTimeline({
  required DateTime day,
  required ShiftType shift,
  required ShiftSettings settings,
  required double baseKcal,
}) {
  final date = dateKey(day);
  final DateTime wake;
  final DateTime sleep;
  DateTime? shiftStart;
  DateTime? shiftEnd;

  if (shift.isWorkingShift) {
    final t = settings.templateFor(shift);
    var start = _at(day, t.startMin);
    // A shift that starts before the wake lead is up belongs to the next
    // morning: the night shift starts at 00:00 after he wakes at 22:00 the
    // evening before.
    if (t.startMin < t.wakeLeadMin) {
      start = start.add(const Duration(days: 1));
    }
    // Wake is a lead time before the shift, so the main meal lands before he
    // leaves. For the night shift that lands on the evening of [day].
    wake = start.subtract(Duration(minutes: t.wakeLeadMin));
    shiftStart = start;
    shiftEnd = start.add(Duration(minutes: t.durationMin));
    sleep = shiftEnd.add(Duration(minutes: t.sleepAfterEndMin));
  } else {
    wake = _at(day, settings.offWakeMin);
    var bed = _at(day, settings.offSleepMin);
    if (!bed.isAfter(wake)) bed = bed.add(const Duration(days: 1));
    sleep = bed;
  }

  final windows = <MealWindow>[];

  if (shift.isWorkingShift) {
    final start = shiftStart!;
    final end = shiftEnd!;
    // Main meal: before the shift, after waking.
    var mainEnd = start.subtract(const Duration(minutes: 30));
    var mainStart = mainEnd.subtract(const Duration(minutes: 60));
    if (mainStart.isBefore(wake.add(const Duration(minutes: 30)))) {
      mainStart = wake.add(const Duration(minutes: 30));
    }
    if (!mainStart.isBefore(mainEnd)) {
      mainStart = mainEnd.subtract(const Duration(minutes: 45));
    }
    windows.add(MealWindow(slot: MealSlot.main, start: mainStart, end: mainEnd));

    // Light protein snack in the middle of the shift.
    final mid = start.add(Duration(minutes: _halfDuration(start, end)));
    windows.add(
      MealWindow(
        slot: MealSlot.snack,
        start: mid.subtract(const Duration(minutes: 30)),
        end: mid.add(const Duration(minutes: 30)),
      ),
    );

    // Small meal after the shift, finished at least an hour before sleep.
    var lightStart = end.add(const Duration(minutes: 10));
    var lightEnd = lightStart.add(const Duration(minutes: 45));
    final latest = sleep.subtract(smallMealGap);
    if (lightEnd.isAfter(latest)) lightEnd = latest;
    if (!lightEnd.isAfter(lightStart)) {
      lightStart = latest.subtract(const Duration(minutes: 30));
      lightEnd = latest;
    }
    windows.add(
      MealWindow(slot: MealSlot.light, start: lightStart, end: lightEnd),
    );
  } else {
    // A day off has no shift to hang the meals on: main at midday, a snack in
    // the afternoon, and a small meal that leaves two hours before sleep.
    final mainStart = wake.add(const Duration(hours: 5));
    windows.add(
      MealWindow(
        slot: MealSlot.main,
        start: mainStart,
        end: mainStart.add(const Duration(hours: 1)),
      ),
    );
    final snackStart = wake.add(const Duration(hours: 8, minutes: 30));
    windows.add(
      MealWindow(
        slot: MealSlot.snack,
        start: snackStart,
        end: snackStart.add(const Duration(minutes: 30)),
      ),
    );
    final lightEnd = sleep.subtract(largeMealGap);
    windows.add(
      MealWindow(
        slot: MealSlot.light,
        start: lightEnd.subtract(const Duration(hours: 1)),
        end: lightEnd,
      ),
    );
  }

  final caffeineCutoff = sleep.subtract(caffeineGap);

  final factor = shift.isWorkingShift
      ? 1 + settings.shiftEnergyPercent / 100
      : 1.0;
  final target = (baseKcal * factor / 10).round() * 10.0;

  return DayTimeline(
    date: date,
    shift: shift,
    wake: wake,
    sleep: sleep,
    shiftStart: shiftStart,
    shiftEnd: shiftEnd,
    caffeineCutoff: caffeineCutoff,
    windows: windows,
    baseKcal: baseKcal,
    targetKcal: target,
  );
}

int _halfDuration(DateTime start, DateTime end) =>
    end.difference(start).inMinutes ~/ 2;
