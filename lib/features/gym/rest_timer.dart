import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/app_strings.dart';
import '../../services/rest_alert.dart';

/// Simple countdown rest timer.
class RestTimer extends StatefulWidget {
  const RestTimer({super.key});

  @override
  State<RestTimer> createState() => RestTimerState();
}

class RestTimerState extends State<RestTimer> {
  static const _presets = [60, 90, 120, 180];
  int _preset = 90;
  int _left = 0;
  Timer? _timer;

  bool get running => _timer != null;

  void startTimer([int? seconds]) {
    _timer?.cancel();
    final total = seconds ?? _preset;
    setState(() => _left = total);
    // Mirrored to an alarm so the alert still lands with the screen off or the
    // app in the background.
    RestAlert.schedule(
      seconds: total,
      title: S.restDoneTitle,
      body: S.restDoneBody,
      channelName: S.restChannel,
    );
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      if (_left <= 1) {
        t.cancel();
        setState(() {
          _left = 0;
          _timer = null;
        });
        _alert();
      } else {
        setState(() => _left--);
      }
    });
  }

  /// Sound and vibration at zero. Uses the same notification id as the alarm,
  /// so if the alarm already fired this replaces it instead of stacking.
  void _alert() {
    RestAlert.fireNow(
      title: S.restDoneTitle,
      body: S.restDoneBody,
      channelName: S.restChannel,
    );
    HapticFeedback.vibrate();
  }

  void stopTimer() {
    _timer?.cancel();
    RestAlert.cancel();
    setState(() {
      _timer = null;
      _left = 0;
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _fmt(int s) =>
      '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            const Icon(Icons.timer_outlined),
            const SizedBox(width: 8),
            Text(S.restTimer),
            const Spacer(),
            if (running)
              Text(_fmt(_left), style: Theme.of(context).textTheme.titleLarge)
            else
              DropdownButton<int>(
                value: _preset,
                items: [
                  for (final p in _presets)
                    DropdownMenuItem(value: p, child: Text(_fmt(p))),
                ],
                onChanged: (v) => setState(() => _preset = v ?? _preset),
              ),
            const SizedBox(width: 8),
            running
                ? IconButton(icon: const Icon(Icons.stop), onPressed: stopTimer)
                : IconButton(
                    icon: const Icon(Icons.play_arrow),
                    onPressed: () => startTimer(),
                  ),
          ],
        ),
      ),
    );
  }
}
