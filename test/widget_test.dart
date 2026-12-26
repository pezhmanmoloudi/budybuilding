import 'dart:io';

import 'package:budybuling/app.dart';
import 'package:budybuling/data/athlete_repository.dart';
import 'package:budybuling/data/models.dart';
import 'package:budybuling/l10n/strings.dart';
import 'package:budybuling/screens/home_screen.dart';
import 'package:budybuling/screens/measurement_form_screen.dart';
import 'package:budybuling/services/file_storage.dart';
import 'package:budybuling/services/settings_controller.dart';
import 'package:budybuling/widgets/document_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeAthleteRepository implements AthleteRepository {
  FakeAthleteRepository([List<Athlete> athletes = const [], List<Measurement> measurements = const []])
      : _athletes = List.of(athletes),
        _measurements = List.of(measurements);

  final List<Athlete> _athletes;
  final List<Measurement> _measurements;

  List<Measurement> get measurementsOfSync => List.of(_measurements);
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

FakeAthleteRepository _aliWithCheckIn({double? tuition}) => FakeAthleteRepository(
      [_athlete(1, 'Ali', 'Rezaei', phone: '0912', email: 'ali@example.com', weight: 80)],
      [
        Measurement(
          id: 5,
          athleteId: 1,
          title: 'Cycle 1 start',
          recordedAt: DateTime(2026, 11, 1),
          values: {
            MeasureField.weight: 80,
            MeasureField.chest: 104,
            if (tuition != null) MeasureField.tuition: tuition
          },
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

Attachment _attachment(String name, {bool media = false, bool video = false}) => Attachment(
      category: media ? AttachmentCategory.media : AttachmentCategory.document,
      isVideo: video,
      relPath: 'attachments/missing_$name',
      originalName: name,
      sizeBytes: 2048,
      createdAt: DateTime(2026, 11, 1),
    );

Future<void> _pumpForm(WidgetTester tester, {required Locale locale, required List<Attachment> attachments}) async {
  tester.view.physicalSize = const Size(800, 3000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      locale: locale,
      supportedLocales: SettingsController.supportedLocales,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: MeasurementFormScreen(
        repository: FakeAthleteRepository(),
        storage: FileStorage(Directory.systemTemp),
        athleteId: 1,
        measurement: _aliWithCheckIn().measurementsOfSync.single,
        attachments: attachments,
      ),
    ),
  );
  await tester.pumpAndSettle();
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
    expect(find.text('Chest (cm)'), findsNothing);
    expect(find.text('104'), findsNothing);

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

  testWidgets('a check-in saves with only a title', (tester) async {
    final repository = _aliWithCheckIn();
    await openNewCheckIn(tester, repository);

    await tester.enterText(find.byKey(const Key('field_title')), 'Monthly check');
    await tester.tap(find.byKey(const Key('save')));
    await tester.pumpAndSettle();

    expect(find.byType(SnackBar), findsNothing);
    expect(find.byType(MeasurementFormScreen), findsNothing);
    final saved = repository.savedMeasurements.single;
    expect((saved.title, saved.notes), ('Monthly check', null));
    expect(saved.values, isEmpty);
    expect(find.text('Monthly check'), findsOneWidget);
  });

  testWidgets('invalid numbers are ignored without errors; only the title is checked', (tester) async {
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
    await enter(MeasureField.bodyFat, '150');
    await tester.tap(find.byKey(const Key('save')));
    await tester.pumpAndSettle();

    expect(find.text('Enter a valid number'), findsNothing);
    expect(find.byType(MeasurementFormScreen), findsNothing);
    expect(repository.savedMeasurements.single.values, {MeasureField.bodyFat: 150});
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

  testWidgets('athlete preview shows name and phone only, without weight', (tester) async {
    final settings = await _settings({SettingsController.localeKey: 'en'});
    await _pumpApp(tester, settings: settings, repository: _aliWithCheckIn());
    await tester.pumpAndSettle();

    expect(find.text('Ali Rezaei'), findsOneWidget);
    expect(find.text('0912'), findsOneWidget);
    expect(find.textContaining('kg'), findsNothing);
    expect(find.textContaining('80'), findsNothing);
  });

  Future<void> openAli(WidgetTester tester, {String? locale, double? tuition}) async {
    final settings = await _settings({if (locale != null) SettingsController.localeKey: locale});
    await _pumpApp(tester, settings: settings, repository: _aliWithCheckIn(tuition: tuition));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ali Rezaei'));
    await tester.pumpAndSettle();
  }

  void expectTitleBesideDate(WidgetTester tester, String date, {required bool dateAfterInLtr}) {
    final title = find.text('Cycle 1 start');
    final dateText = find.text(date);
    final row = find.ancestor(of: title, matching: find.byType(Row)).first;
    expect(find.descendant(of: row, matching: dateText), findsOneWidget);
    expect(tester.getCenter(title).dy, closeTo(tester.getCenter(dateText).dy, 4));
    final dateX = tester.getCenter(dateText).dx;
    final titleX = tester.getCenter(title).dx;
    expect(dateAfterInLtr ? dateX > titleX : dateX < titleX, isTrue);
  }

  testWidgets('check-in preview shows the title with the date beside it in English', (tester) async {
    await openAli(tester, locale: 'en');
    expectTitleBesideDate(tester, '2026/11/01', dateAfterInLtr: true);
  });

  testWidgets('check-in preview puts the date to the left of the title in Persian RTL', (tester) async {
    await openAli(tester);
    expectTitleBesideDate(tester, '۲۰۲۶/۱۱/۰۱', dateAfterInLtr: false);
  });

  testWidgets('check-in card shows only the title and date', (tester) async {
    final settings = await _settings({SettingsController.localeKey: 'en'});
    final repository = FakeAthleteRepository(
      [_athlete(1, 'Ali', 'Rezaei', weight: 80)],
      [
        Measurement(
          id: 5,
          athleteId: 1,
          title: 'Cycle 1 start',
          recordedAt: DateTime(2026, 11, 1),
          values: const {
            MeasureField.weight: 80,
            MeasureField.height: 180,
            MeasureField.chest: 104,
            MeasureField.tuition: 2500000,
          },
          notes: 'Felt strong',
          createdAt: DateTime(2026, 11, 1),
          updatedAt: DateTime(2026, 11, 1),
        ),
      ],
    );
    await _pumpApp(tester, settings: settings, repository: repository);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ali Rezaei'));
    await tester.pumpAndSettle();

    final card = find.ancestor(of: find.text('Cycle 1 start'), matching: find.byType(InkWell)).first;
    final texts = tester.widgetList<Text>(find.descendant(of: card, matching: find.byType(Text)));
    expect(texts.map((text) => text.data), ['Cycle 1 start', '2026/11/01']);
    for (final hidden in ['Weight (kg)', 'Chest (cm)', 'Tuition', 'BMI', 'Felt strong', '2500000']) {
      expect(find.text(hidden), findsNothing, reason: hidden);
    }
  });

  testWidgets('tuition sits next to body fat, is optional and accepts only numbers', (tester) async {
    final repository = _aliWithCheckIn();
    await openNewCheckIn(tester, repository);
    final tuition = find.byKey(const Key('field_tuition'));
    final bodyFat = find.byKey(const Key('field_bodyFat'));
    await tester.ensureVisible(tuition);
    await tester.pumpAndSettle();

    expect(find.text('Tuition'), findsOneWidget);
    expect(tester.getTopLeft(tuition).dy, tester.getTopLeft(bodyFat).dy);
    expect(tester.getCenter(tuition).dx, greaterThan(tester.getCenter(bodyFat).dx));

    await tester.enterText(find.byKey(const Key('field_title')), 'Monthly fee');
    await tester.enterText(find.byKey(const Key('field_bodyFat')), '15');
    await tester.tap(find.byKey(const Key('save')));
    await tester.pumpAndSettle();
    expect(repository.savedMeasurements.single.values, {MeasureField.bodyFat: 15});
  });

  testWidgets('invalid tuition is ignored and Persian digits are saved', (tester) async {
    final repository = _aliWithCheckIn();
    await openNewCheckIn(tester, repository);
    final tuition = find.byKey(const Key('field_tuition'));

    await tester.enterText(find.byKey(const Key('field_title')), 'Monthly fee');
    await tester.ensureVisible(tuition);
    await tester.enterText(tuition, 'abc');
    await tester.tap(find.byKey(const Key('save')));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid number'), findsNothing);
    expect(repository.savedMeasurements.single.values, isEmpty);

    await tester.tap(find.byKey(const Key('add_record')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('field_title')), 'Monthly fee 2');
    await tester.ensureVisible(tuition);
    await tester.enterText(tuition, '۲۵۰۰۰۰۰');
    await tester.tap(find.byKey(const Key('save')));
    await tester.pumpAndSettle();
    expect(repository.savedMeasurements.last.values, {MeasureField.tuition: 2500000});
  });

  testWidgets('tuition label is Persian in the Persian locale', (tester) async {
    await openAli(tester);
    await tester.tap(find.byKey(const Key('add_record')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('field_tuition')));
    expect(
      find.descendant(of: find.byKey(const Key('field_tuition')), matching: find.text('شهریه')),
      findsOneWidget,
    );
  });

  final formAttachments = [
    _attachment('front.jpg', media: true),
    _attachment('pose.mp4', media: true, video: true),
    _attachment('plan.pdf'),
  ];

  testWidgets('form lists attachments as compact rows stacked one per row', (tester) async {
    await _pumpForm(tester, locale: const Locale('en'), attachments: formAttachments);

    expect(find.byType(GridView), findsNothing);
    final tiles = find.byType(DocumentTile);
    expect(tiles, findsNWidgets(3));
    final rects = [for (var i = 0; i < 3; i++) tester.getRect(tiles.at(i))];
    for (final rect in rects) {
      expect(rect.left, rects.first.left);
      expect(rect.width, rects.first.width);
      expect(rect.height, lessThanOrEqualTo(72));
    }
    expect(rects[0].top < rects[1].top && rects[1].top < rects[2].top, isTrue);
    for (var i = 0; i < 3; i++) {
      expect(find.descendant(of: tiles.at(i), matching: find.byTooltip('Remove')), findsOneWidget);
    }
    expect(find.text('JPG · 2.0 KB'), findsOneWidget);
    expect(find.text('MP4 · 2.0 KB'), findsOneWidget);
    expect(find.text('PDF · 2.0 KB'), findsOneWidget);

    await tester.tap(find.descendant(of: tiles.first, matching: find.byTooltip('Remove')));
    await tester.pumpAndSettle();
    expect(find.byType(DocumentTile), findsNWidgets(2));
    expect(find.text('front.jpg'), findsNothing);
  });

  testWidgets('compact attachment rows mirror in Persian RTL', (tester) async {
    await _pumpForm(tester, locale: const Locale('fa'), attachments: formAttachments);

    final tile = find.byType(DocumentTile).first;
    final name = find.descendant(of: tile, matching: find.text('front.jpg'));
    final remove = find.descendant(of: tile, matching: find.byTooltip('حذف'));
    expect(tester.getCenter(remove).dx, lessThan(tester.getCenter(name).dx));
    expect(tester.getTopRight(name).dx, lessThan(tester.getTopRight(tile).dx - 40));
  });
}
