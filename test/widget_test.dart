import 'dart:io';

import 'package:budybuling/app.dart';
import 'package:budybuling/data/athlete_repository.dart';
import 'package:budybuling/data/models.dart';
import 'package:budybuling/screens/home_screen.dart';
import 'package:budybuling/services/file_storage.dart';
import 'package:budybuling/services/settings_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeAthleteRepository implements AthleteRepository {
  FakeAthleteRepository([List<Athlete> athletes = const []]) : _athletes = List.of(athletes);

  final List<Athlete> _athletes;
  final List<int> deletedIds = [];

  @override
  Future<List<Athlete>> listAthletes() async => List.of(_athletes);

  @override
  Future<Athlete?> getAthlete(int id) async {
    for (final athlete in _athletes) {
      if (athlete.id == id) return athlete;
    }
    return null;
  }

  @override
  Future<List<Attachment>> attachmentsOf(int athleteId) async => const [];

  @override
  Future<int> saveAthlete(Athlete athlete, {List<Attachment> added = const [], List<Attachment> removed = const []}) async =>
      athlete.id ?? 999;

  @override
  Future<void> deleteAthletes(Iterable<int> ids) async {
    deletedIds.addAll(ids);
    _athletes.removeWhere((athlete) => ids.contains(athlete.id));
  }
}

Athlete _athlete(int id, String name, {int? age, double? weight}) => Athlete(
      id: id,
      fullName: name,
      age: age,
      weightKg: weight,
      createdAt: DateTime(2026, 1, id),
      updatedAt: DateTime(2026, 1, id),
    );

Future<SettingsController> _settings([Map<String, Object> values = const {}]) async {
  SharedPreferences.setMockInitialValues(values);
  return SettingsController.load();
}

Future<void> _pumpApp(
  WidgetTester tester, {
  required SettingsController settings,
  FakeAthleteRepository? repository,
  Duration splash = Duration.zero,
}) async {
  await tester.pumpWidget(
    BudybulingApp(
      settings: settings,
      repository: repository ?? FakeAthleteRepository(),
      storage: FileStorage(Directory.systemTemp),
      splashDuration: splash,
    ),
  );
}

TextDirection _homeDirection(WidgetTester tester) => Directionality.of(tester.element(find.byType(HomeScreen)));

void main() {
  testWidgets('splash shows the app name, then opens Home after 2 seconds', (tester) async {
    final settings = await _settings({SettingsController.localeKey: 'en'});
    await _pumpApp(tester, settings: settings, splash: const Duration(seconds: 2));

    expect(find.text('budybuling'), findsOneWidget);
    expect(find.byType(HomeScreen), findsNothing);

    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('No athletes yet'), findsOneWidget);
  });

  testWidgets('first launch is Persian RTL and the globe switches to English LTR', (tester) async {
    final settings = await _settings();
    await _pumpApp(tester, settings: settings);
    await tester.pumpAndSettle();

    expect(_homeDirection(tester), TextDirection.rtl);
    expect(find.text('هنوز ورزشکاری ثبت نشده است'), findsOneWidget);

    await tester.tap(find.byKey(const Key('globe')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('lang_en')));
    await tester.pumpAndSettle();

    expect(_homeDirection(tester), TextDirection.ltr);
    expect(find.text('No athletes yet'), findsOneWidget);
    expect(settings.locale.languageCode, 'en');
  });

  testWidgets('header icons are ordered trash, globe, theme', (tester) async {
    final settings = await _settings({SettingsController.localeKey: 'en'});
    await _pumpApp(tester, settings: settings);
    await tester.pumpAndSettle();

    final trash = tester.getCenter(find.byKey(const Key('trash'))).dx;
    final globe = tester.getCenter(find.byKey(const Key('globe'))).dx;
    final theme = tester.getCenter(find.byKey(const Key('theme'))).dx;
    expect(trash < globe && globe < theme, isTrue);
  });

  testWidgets('long press selects, activates trash, and confirmed delete removes athletes', (tester) async {
    final settings = await _settings({SettingsController.localeKey: 'en'});
    final repository = FakeAthleteRepository([
      _athlete(1, 'Ali Rezaei', age: 25, weight: 80),
      _athlete(2, 'Sara Ahmadi', age: 31, weight: 62),
    ]);
    await _pumpApp(tester, settings: settings, repository: repository);
    await tester.pumpAndSettle();

    IconButton trashButton() => tester.widget<IconButton>(find.byKey(const Key('trash')));
    expect(trashButton().onPressed, isNull);

    await tester.longPress(find.text('Ali Rezaei'));
    await tester.pumpAndSettle();
    expect(trashButton().onPressed, isNotNull);
    expect(find.text('1 selected'), findsOneWidget);

    await tester.tap(find.text('Sara Ahmadi'));
    await tester.pumpAndSettle();
    expect(find.text('2 selected'), findsOneWidget);

    await tester.tap(find.byKey(const Key('trash')));
    await tester.pumpAndSettle();
    expect(find.text('Are you sure you want to delete the selected item(s)?'), findsOneWidget);

    await tester.tap(find.byKey(const Key('confirm_delete')));
    await tester.pumpAndSettle();

    expect(repository.deletedIds, unorderedEquals([1, 2]));
    expect(find.text('No athletes yet'), findsOneWidget);
    expect(trashButton().onPressed, isNull);
  });

  testWidgets('search filters the list in real time', (tester) async {
    final settings = await _settings({SettingsController.localeKey: 'en'});
    final repository = FakeAthleteRepository([
      _athlete(1, 'Ali Rezaei', age: 25),
      _athlete(2, 'Sara Ahmadi', age: 31),
    ]);
    await _pumpApp(tester, settings: settings, repository: repository);
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('search')), 'SARA');
    await tester.pumpAndSettle();
    expect(find.text('Sara Ahmadi'), findsOneWidget);
    expect(find.text('Ali Rezaei'), findsNothing);

    await tester.enterText(find.byKey(const Key('search')), '۲۵');
    await tester.pumpAndSettle();
    expect(find.text('Ali Rezaei'), findsOneWidget);
    expect(find.text('Sara Ahmadi'), findsNothing);
  });

  testWidgets('theme switcher applies and persists dark mode', (tester) async {
    final settings = await _settings({SettingsController.localeKey: 'en'});
    await _pumpApp(tester, settings: settings);
    await tester.pumpAndSettle();

    expect(settings.themeMode, ThemeMode.light);

    await tester.tap(find.byKey(const Key('theme')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('theme_dark')));
    await tester.pumpAndSettle();

    expect(settings.themeMode, ThemeMode.dark);
    expect(Theme.of(tester.element(find.byType(HomeScreen))).brightness, Brightness.dark);
  });
}
