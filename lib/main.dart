import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'data/food_repository.dart';
import 'data/gym_repository.dart';
import 'data/progress_repository.dart';
import 'data/settings_repository.dart';
import 'data/weight_repository.dart';
import 'features/home/home_shell.dart';
import 'services/app_nav.dart';
import 'services/widget_bridge.dart';
import 'l10n/app_strings.dart';
import 'state/app_state.dart';
import 'theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Taps on the home-screen widget arrive here once the app is running.
  const links = MethodChannel('dev.sahha.sahha/links');
  links.setMethodCallHandler((call) async {
    if (call.method == 'open' && call.arguments is String) {
      AppNav.handle(call.arguments as String);
    }
    return null;
  });
  runApp(const MufasaApp());
}

class MufasaApp extends StatelessWidget {
  const MufasaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
            create: (_) => SettingsState(SettingsRepository())..load()),
        ChangeNotifierProvider(
            create: (_) => FoodState(FoodRepository())..load()),
        ChangeNotifierProvider(create: (_) => GymState(GymRepository())..load()),
        ChangeNotifierProvider(
            create: (_) => WeightState(WeightRepository())..load()),
        ChangeNotifierProvider(
            create: (_) => ProgressState(ProgressRepository())..load()),
        ChangeNotifierProvider(
          create: (ctx) => AdaptiveState(ctx.read<SettingsState>())
            ..boot(),
        ),
        ChangeNotifierProvider(
          create: (ctx) => PlanState(ctx.read<SettingsState>())..load(),
        ),
      ],
      child: Consumer<SettingsState>(
        builder: (context, settings, _) {
          final lang = settings.settings.language;
          S.setLang(lang);
          return WidgetSync(
            child: MaterialApp(
            title: S.appName,
            debugShowCheckedModeBanner: false,
            locale: Locale(lang),
            supportedLocales: const [Locale('en'), Locale('ar')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: ThemeMode.system,
              home: const HomeShell(),
            ),
          );
        },
      ),
    );
  }
}
