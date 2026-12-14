import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahha/features/gym/rest_timer.dart';

void main() {
  testWidgets('starting the rest timer schedules the background alert', (
    tester,
  ) async {
    final calls = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('dev.sahha.sahha/rest'),
      (call) async {
        calls.add(call);
        return true;
      },
    );

    final key = GlobalKey<RestTimerState>();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: RestTimer(key: key)),
      ),
    );

    key.currentState!.startTimer(3);
    await tester.pump();
    expect(calls.map((c) => c.method), contains('schedule'));
    final args =
        calls.firstWhere((c) => c.method == 'schedule').arguments as Map;
    expect(args['seconds'], 3);
    expect((args['title'] as String).isNotEmpty, isTrue);

    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(calls.map((c) => c.method), contains('notifyNow'));

    key.currentState!.stopTimer();
    await tester.pump();
    expect(calls.map((c) => c.method), contains('cancel'));

    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('dev.sahha.sahha/rest'),
      null,
    );
  });
}
