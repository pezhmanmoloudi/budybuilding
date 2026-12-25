import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'data/athlete_repository.dart';
import 'screens/home_screen.dart';
import 'screens/splash_screen.dart';
import 'services/file_storage.dart';
import 'services/settings_controller.dart';
import 'theme/app_theme.dart';

class BudybulingApp extends StatelessWidget {
  const BudybulingApp({
    super.key,
    required this.settings,
    required this.repository,
    required this.storage,
    this.splashDuration = const Duration(seconds: 2),
  });

  final SettingsController settings;
  final AthleteRepository repository;
  final FileStorage storage;
  final Duration splashDuration;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) => MaterialApp(
        title: 'budybuling',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(Brightness.light),
        darkTheme: buildAppTheme(Brightness.dark),
        themeMode: settings.themeMode,
        locale: settings.locale,
        supportedLocales: SettingsController.supportedLocales,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: SplashScreen(
          duration: splashDuration,
          nextScreenBuilder: (context) => HomeScreen(repository: repository, storage: storage, settings: settings),
        ),
      ),
    );
  }
}
