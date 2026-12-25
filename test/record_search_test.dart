import 'package:budybuling/data/models.dart';
import 'package:budybuling/utils/record_search.dart';
import 'package:flutter_test/flutter_test.dart';

Measurement _record(int id, String title, DateTime date, {double? weight, String? notes}) => Measurement(
      id: id,
      athleteId: 1,
      title: title,
      recordedAt: date,
      values: {if (weight != null) MeasureField.weight: weight},
      notes: notes,
      createdAt: date,
      updatedAt: date,
    );

void main() {
  final cycle = _record(1, 'Cycle 2 start', DateTime(2026, 10, 1), weight: 82, notes: 'New program');
  final march = _record(2, 'شروع دوره', DateTime(2026, 11, 15), weight: 80);
  final sameDay = _record(3, 'Cycle 2 start', DateTime(2026, 11, 15));
  final records = [cycle, march, sameDay];

  List<int?> ids(List<Measurement> list) => list.map((r) => r.id).toList();

  group('matchesRecordQuery', () {
    test('matches title, notes and date, with Persian or Arabic input', () {
      expect(matchesRecordQuery(cycle, 'CYCLE'), isTrue);
      expect(matchesRecordQuery(cycle, 'program'), isTrue);
      expect(matchesRecordQuery(cycle, '2026/10'), isTrue);
      expect(matchesRecordQuery(march, '۲۰۲۶/۱۱/۱۵'), isTrue);
      expect(matchesRecordQuery(march, 'شروع'), isTrue);
    });

    test('requires every word to match some field', () {
      expect(matchesRecordQuery(cycle, 'cycle program'), isTrue);
      expect(matchesRecordQuery(cycle, 'cycle 2026/11'), isFalse);
    });

    test('an empty query matches everything', () {
      expect(matchesRecordQuery(cycle, '  '), isTrue);
    });
  });

  group('sortRecords', () {
    test('newest and oldest break same-day ties by id descending', () {
      expect(ids(sortRecords(records, RecordSort.newest)), [3, 2, 1]);
      expect(ids(sortRecords(records, RecordSort.oldest)), [1, 3, 2]);
    });

    test('title sorts alphabetically and breaks ties by id descending', () {
      expect(ids(sortRecords(records, RecordSort.title)), [3, 1, 2]);
    });

    test('weight sorts heaviest first with missing weights last', () {
      expect(ids(sortRecords(records, RecordSort.weight)), [1, 2, 3]);
    });
  });
}
