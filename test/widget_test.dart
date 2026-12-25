import 'dart:io';

import 'package:budybuling/app.dart';
import 'package:budybuling/data/athlete_repository.dart';
import 'package:budybuling/data/models.dart';
import 'package:budybuling/l10n/strings.dart';
import 'package:budybuling/screens/home_screen.dart';
import 'package:budybuling/screens/measurement_form_screen.dart';
import 'package:budybuling/services/file_storage.dart';
import 'package:budybuling/services/settings_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeAthleteRepository implements AthleteRepository {
  FakeAthleteRepository([List<Athlete> athletes = const [], List<Measurement> measurements = const []])
      : _athletes = List.of(athletes),
        _measurements = List.of(measurements);

  final List<Athlete> _athletes;
  final List<Measurement> _measurements;
  final List<int> deletedIds = [];
  final List<Measurement> savedMeasurements = [];
  final List<int> deletedMeasurementIds = [];
  final List<Athlete> savedAthletes = [];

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
  Future<List<Measurement>> measurementsOf(int athleteId) async =>
      _measurements.where((measurement) => measurement.athleteId == athleteId).toList();

  @override
  Future<int> saveMeasurement(
    Measurement measurement, {
    List<Attachment> added = const [],
    List<Attachment> removed = const [],
  }) async {
    savedMeasurements.add(measurement);
    _measurements.insert(0, measurement);
    return measurement.id ?? 999;
  }

  @override
  Future<void> deleteMeasurements(Iterable<int> ids) async {
    deletedMeasurementIds.addAll(ids);
    _measurements.removeWhere((measurement) => ids.contains(measurement.id));
  }

  @override
  Future<int> saveAthlete(Athlete athlete) async {
    savedAthletes.add(athlete);
    return athlete.id ?? 999;
  }

  @override
  Future<void> deleteAthletes(Iterable<int> ids) async {
    deletedIds.addAll(ids);
    _athletes.removeWhere((athlete) => ids.contains(athlete.id));
  }
}

Athlete _athlete(int id, String first, String last, {String? phone, String? email, double? weight}) => Athlete(
      id: id,
      firstName: first,
      lastName: last,
      phone: phone,
      email: email,
      latestWeightKg: weight,
      createdAt: DateTime(2026, 1, id),
      updatedAt: DateTime(2026, 1, id),
    );

FakeAthleteRepository _aliWithCheckIn() => FakeAthleteRepository(
      [_athlete(1, 'Ali', 'Rezaei', phone: '0912', email: 'ali@example.com', weight: 80)],
      [
        Measurement(
          id: 5,
          athleteId: 1,
          title: 'Cycle 1 start',
          recordedAt: DateTime(2026, 11, 1),
          values: const {MeasureField.weight: 80, MeasureField.chest: 104},
          createdAt: DateTime(2026, 11, 1),
          updatedAt: DateTime(2026, 11, 1),
        ),
      ],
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
      _athlete(1, 'Ali', 'Rezaei', weight: 80),
      _athlete(2, 'Sara', 'Ahmadi', weight: 62),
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
      _athlete(1, 'Ali', 'Rezaei', weight: 80),
      _athlete(2, 'Sara', 'Ahmadi', weight: 62),
    ]);
    await _pumpApp(tester, settings: settings, repository: repository);
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('search')), 'SARA');
    await tester.pumpAndSettle();
    expect(find.text('Sara Ahmadi'), findsOneWidget);
    expect(find.text('Ali Rezaei'), findsNothing);

    await tester.enterText(find.byKey(const Key('search')), '۸۰');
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

  testWidgets('profile shows identity only and check-ins can be added with today as the default date', (tester) async {
    final settings = await _settings({SettingsController.localeKey: 'en'});
    final repository = _aliWithCheckIn();
    await _pumpApp(tester, settings: settings, repository: repository);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ali Rezaei'));
    await tester.pumpAndSettle();

    expect(find.text('0912'), findsOneWidget);
    expect(find.text('ali@example.com'), findsOneWidget);
    expect(find.byType(TabBar), findsNothing);
    expect(find.text('Photos & Videos'), findsNothing);
    expect(find.text('Check-ins (1)'), findsOneWidget);
    expect(find.text('2026/11/01'), findsOneWidget);
    expect(find.text('Chest (cm)'), findsOneWidget);
    expect(find.text('104'), findsOneWidget);

    await tester.tap(find.byKey(const Key('add_record')));
    await tester.pumpAndSettle();

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    expect(find.text(S.of(tester.element(find.byKey(const Key('field_date')))).date(today)), findsOneWidget);
    expect(find.text('Weight (kg)'), findsOneWidget);
    expect(find.text('Body fat (%)'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('field_title')), 'Monthly check');
    await tester.enterText(find.byKey(const Key('field_weight')), '81.5');
    await tester.enterText(find.byKey(const Key('field_arm')), '39');
    await tester.tap(find.byKey(const Key('save')));
    await tester.pumpAndSettle();

    final saved = repository.savedMeasurements.single;
    expect(saved.athleteId, 1);
    expect(saved.title, 'Monthly check');
    expect(saved.recordedAt, today);
    expect(saved.values, {MeasureField.weight: 81.5, MeasureField.arm: 39});
    expect(find.text('Check-ins (2)'), findsOneWidget);
  });

  testWidgets('long-pressing a check-in selects it and the trash deletes it after confirmation', (tester) async {
    final settings = await _settings({SettingsController.localeKey: 'en'});
    final repository = _aliWithCheckIn();
    await _pumpApp(tester, settings: settings, repository: repository);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ali Rezaei'));
    await tester.pumpAndSettle();

    final addRecord = find.byKey(const Key('add_record'));
    expect(find.descendant(of: addRecord, matching: find.text('Add check-in')), findsNothing);
    expect(find.byTooltip('Add check-in'), findsOneWidget);
    final semantics = tester.getSemantics(addRecord);
    expect((semantics.tooltip, semantics.flagsCollection.isButton), ('Add check-in', true));

    await tester.longPress(find.text('2026/11/01'));
    await tester.pumpAndSettle();
    expect(find.text('1 selected'), findsOneWidget);
    expect(addRecord, findsNothing);

    await tester.tap(find.byKey(const Key('trash')));
    await tester.pumpAndSettle();
    expect(find.text('Are you sure you want to delete the selected item(s)?'), findsOneWidget);

    await tester.tap(find.byKey(const Key('confirm_delete')));
    await tester.pumpAndSettle();

    expect(repository.deletedMeasurementIds, [5]);
    expect(find.text('No check-ins yet'), findsOneWidget);
    expect(find.text('1 selected'), findsNothing);
  });

  testWidgets('tapping a check-in opens it with its photos, videos and documents sections', (tester) async {
    final settings = await _settings({SettingsController.localeKey: 'en'});
    await _pumpApp(tester, settings: settings, repository: _aliWithCheckIn());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ali Rezaei'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('2026/11/01'));
    await tester.pumpAndSettle();

    expect(find.text('Edit check-in'), findsOneWidget);
    expect(find.byKey(const Key('delete_record')), findsOneWidget);
    final formList = find.descendant(of: find.byType(MeasurementFormScreen), matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(find.text('Documents & Files'), 200, scrollable: formList);
    expect(find.text('Photos & Videos'), findsOneWidget);
    expect(find.text('Documents & Files'), findsOneWidget);
  });

  Future<void> openNewCheckIn(WidgetTester tester, FakeAthleteRepository repository) async {
    final settings = await _settings({SettingsController.localeKey: 'en'});
    await _pumpApp(tester, settings: settings, repository: repository);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ali Rezaei'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add_record')));
    await tester.pumpAndSettle();
  }

  testWidgets('a blank title shows an inline error and nothing is saved', (tester) async {
    final repository = _aliWithCheckIn();
    await openNewCheckIn(tester, repository);

    await tester.enterText(find.byKey(const Key('field_weight')), '80');
    await tester.enterText(find.byKey(const Key('field_title')), '   ');
    await tester.tap(find.byKey(const Key('save')));
    await tester.pumpAndSettle();

    expect(find.text('This field is required'), findsOneWidget);
    expect(find.byType(MeasurementFormScreen), findsOneWidget);
    expect(repository.savedMeasurements, isEmpty);
  });

  testWidgets('saving a check-in with only a title is blocked with a short message', (tester) async {
    final repository = _aliWithCheckIn();
    await openNewCheckIn(tester, repository);

    await tester.enterText(find.byKey(const Key('field_title')), 'Monthly check');
    await tester.tap(find.byKey(const Key('save')));
    await tester.pumpAndSettle();

    expect(find.text('No data entered'), findsOneWidget);
    expect(find.byType(MeasurementFormScreen), findsOneWidget);
    expect(repository.savedMeasurements, isEmpty);

    await tester.tap(find.byTooltip('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byType(MeasurementFormScreen), findsNothing);
  });

  testWidgets('invalid numbers show inline errors and block saving; only filled fields are checked', (tester) async {
    final repository = _aliWithCheckIn();
    await openNewCheckIn(tester, repository);

    Future<void> enter(MeasureField field, String text) async {
      final finder = find.byKey(Key('field_${field.name}'));
      await tester.ensureVisible(finder);
      await tester.enterText(finder, text);
    }

    await tester.enterText(find.byKey(const Key('field_title')), 'Monthly check');
    await enter(MeasureField.weight, 'abc');
    await enter(MeasureField.arm, '-5');
    await enter(MeasureField.bodyFat, '101');
    await tester.tap(find.byKey(const Key('save')));
    await tester.pumpAndSettle();

    expect(find.text('Enter a valid number'), findsNWidgets(3));
    expect(repository.savedMeasurements, isEmpty);

    await enter(MeasureField.weight, '۸۱٫۵');
    await enter(MeasureField.arm, '');
    await enter(MeasureField.bodyFat, '100');
    await tester.tap(find.byKey(const Key('save')));
    await tester.pumpAndSettle();

    expect(repository.savedMeasurements.single.values, {MeasureField.weight: 81.5, MeasureField.bodyFat: 100});
  });

  testWidgets('check-ins can be searched by title or date and sorted', (tester) async {
    final settings = await _settings({SettingsController.localeKey: 'en'});
    Measurement record(int id, String title, DateTime date, double weight) => Measurement(
          id: id,
          athleteId: 1,
          title: title,
          recordedAt: date,
          values: {MeasureField.weight: weight},
          createdAt: date,
          updatedAt: date,
        );
    final repository = FakeAthleteRepository(
      [_athlete(1, 'Ali', 'Rezaei')],
      [
        record(1, 'Bulk start', DateTime(2026, 9, 1), 85),
        record(2, 'Cut week 4', DateTime(2026, 10, 1), 82),
        record(3, 'Arm day', DateTime(2026, 11, 1), 80),
      ],
    );
    await _pumpApp(tester, settings: settings, repository: repository);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ali Rezaei'));
    await tester.pumpAndSettle();

    List<String> titles() =>
        ['Bulk start', 'Cut week 4', 'Arm day'].where((title) => find.text(title).evaluate().isNotEmpty).toList()
          ..sort((a, b) => tester.getTopLeft(find.text(a)).dy.compareTo(tester.getTopLeft(find.text(b)).dy));

    expect(titles(), ['Arm day', 'Cut week 4', 'Bulk start']);

    await tester.tap(find.byKey(const Key('record_sort')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Oldest').last);
    await tester.pumpAndSettle();
    expect(titles(), ['Bulk start', 'Cut week 4', 'Arm day']);

    await tester.tap(find.byKey(const Key('record_sort')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Title').last);
    await tester.pumpAndSettle();
    expect(titles(), ['Arm day', 'Bulk start', 'Cut week 4']);

    await tester.enterText(find.byKey(const Key('record_search')), 'CUT');
    await tester.pumpAndSettle();
    expect(titles(), ['Cut week 4']);

    await tester.enterText(find.byKey(const Key('record_search')), '۲۰۲۶/۰۹');
    await tester.pumpAndSettle();
    expect(titles(), ['Bulk start']);

    await tester.enterText(find.byKey(const Key('record_search')), 'nothing');
    await tester.pumpAndSettle();
    expect(titles(), isEmpty);
    expect(find.text('No check-ins match your search'), findsOneWidget);
  });

  testWidgets('add check-in is icon-only in Persian and hidden while selecting', (tester) async {
    final settings = await _settings();
    await _pumpApp(tester, settings: settings, repository: _aliWithCheckIn());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ali Rezaei'));
    await tester.pumpAndSettle();

    final addRecord = find.byKey(const Key('add_record'));
    expect(find.descendant(of: addRecord, matching: find.byIcon(Icons.add)), findsOneWidget);
    expect(find.descendant(of: addRecord, matching: find.byType(Text)), findsNothing);
    expect(tester.getSemantics(addRecord).tooltip, 'افزودن اندازه‌گیری');

    await tester.longPress(find.text('۲۰۲۶/۱۱/۰۱'));
    await tester.pumpAndSettle();
    expect(find.text('۱ مورد انتخاب شد'), findsOneWidget);
    expect(addRecord, findsNothing);
  });

  testWidgets('athlete form has identity fields only and validates an optional email', (tester) async {
    final settings = await _settings({SettingsController.localeKey: 'en'});
    final repository = FakeAthleteRepository();
    await _pumpApp(tester, settings: settings, repository: repository);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add')));
    await tester.pumpAndSettle();

    for (final key in ['field_first_name', 'field_last_name', 'field_phone', 'field_email']) {
      expect(find.byKey(Key(key)), findsOneWidget, reason: key);
    }
    for (final label in ['Weight (kg)', 'Height (cm)', 'Photos & Videos', 'Documents & Files']) {
      expect(find.text(label), findsNothing, reason: label);
    }

    await tester.enterText(find.byKey(const Key('field_first_name')), 'Sara');
    await tester.enterText(find.byKey(const Key('field_email')), 'sara@');
    await tester.tap(find.byKey(const Key('save')));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid email'), findsOneWidget);
    expect(repository.savedAthletes, isEmpty);

    await tester.enterText(find.byKey(const Key('field_email')), ' sara@example.com ');
    await tester.tap(find.byKey(const Key('save')));
    await tester.pumpAndSettle();
    final saved = repository.savedAthletes.single;
    expect((saved.firstName, saved.email), ('Sara', 'sara@example.com'));
  });
}
