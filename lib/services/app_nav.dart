import 'package:flutter/foundation.dart';

/// Bridges taps on the home-screen widget to the running app.
///
/// The native widget sends one of these actions when it is tapped; the shell
/// listens on [tab] and the screens listen on the other two.
class AppNav {
  AppNav._();

  /// 0 home, 1 food, 2 gym, 3 progress.
  static final ValueNotifier<int> tab = ValueNotifier<int>(0);
  static final ValueNotifier<int> addMeal = ValueNotifier<int>(0);
  static final ValueNotifier<int> startWorkout = ValueNotifier<int>(0);

  static void handle(String action) {
    switch (action) {
      case 'add_meal':
        tab.value = 1;
        addMeal.value++;
        break;
      case 'start_workout':
        tab.value = 2;
        startWorkout.value++;
        break;
      default:
        break;
    }
  }
}
