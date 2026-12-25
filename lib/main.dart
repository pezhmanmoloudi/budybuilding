import 'package:flutter/material.dart';

import 'app.dart';
import 'data/athlete_repository.dart';
import 'data/database.dart';
import 'services/file_storage.dart';
import 'services/settings_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final storage = await FileStorage.create();
  final database = await AppDatabase.open();
  final settings = await SettingsController.load();
  runApp(
    BudybulingApp(
      settings: settings,
      repository: AthleteRepository(database, storage),
      storage: storage,
    ),
  );
}
