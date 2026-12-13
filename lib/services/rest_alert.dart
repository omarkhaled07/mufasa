import 'package:flutter/services.dart';

/// Rest timer alerts that survive the screen turning off or the app going to
/// the background: the countdown is mirrored to an Android alarm that posts a
/// notification with sound and vibration, and the in-app timer fires the same
/// notification when it reaches zero in the foreground. Both use one
/// notification id, so a late duplicate replaces the first instead of stacking.
class RestAlert {
  RestAlert._();

  static const MethodChannel _channel = MethodChannel('dev.sahha.sahha/rest');

  /// Schedules the "rest finished" notification [seconds] from now.
  static Future<void> schedule({
    required int seconds,
    required String title,
    required String body,
    required String channelName,
  }) async {
    try {
      await _channel.invokeMethod<void>('schedule', {
        'seconds': seconds,
        'title': title,
        'body': body,
        'channel': channelName,
      });
    } catch (_) {
      // No platform (tests, desktop) or notifications unavailable: the
      // in-app countdown still runs, it just cannot outlive the app.
    }
  }

  /// Cancels a scheduled alert and clears any notification already shown.
  static Future<void> cancel() async {
    try {
      await _channel.invokeMethod<void>('cancel');
    } catch (_) {}
  }

  /// Sounds and vibrates right now (rest reached zero with the app in front).
  static Future<void> fireNow({
    required String title,
    required String body,
    required String channelName,
  }) async {
    try {
      await _channel.invokeMethod<void>('notifyNow', {
        'title': title,
        'body': body,
        'channel': channelName,
      });
    } catch (_) {}
  }
}
