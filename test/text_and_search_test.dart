import 'package:budybuling/data/models.dart';
import 'package:budybuling/utils/athlete_search.dart';
import 'package:budybuling/utils/text_utils.dart';
import 'package:flutter_test/flutter_test.dart';

Athlete _athlete(int id, String name, {String? phone, int? age, double? weight}) => Athlete(
      id: id,
      fullName: name,
      phone: phone,
      age: age,
      weightKg: weight,
      createdAt: DateTime(2026, 1, id),
      updatedAt: DateTime(2026, 1, id),
    );

void main() {
  group('normalizeText', () {
    test('maps Arabic yeh and kaf to Persian forms', () {
      expect(normalizeText('علي كريمي'), 'علی کریمی');
    });

    test('converts Persian and Arabic digits to ASCII', () {
      expect(normalizeText('۱۲۳٤٥'), '12345');
    });

    test('ignores case, extra spaces and zero-width non-joiners', () {
      expect(normalizeText('  ALI   Reza '), 'ali reza');
      expect(normalizeText('علی‌رضا'), 'علیرضا');
    });
  });

  group('number helpers', () {
    test('parseLocalizedNumber accepts Persian digits and decimal separators', () {
      expect(parseLocalizedNumber('۷۲٫۵'), 72.5);
      expect(parseLocalizedNumber('72,5'), 72.5);
      expect(parseLocalizedNumber(' 80 '), 80);
      expect(parseLocalizedNumber(''), isNull);
      expect(parseLocalizedNumber('abc'), isNull);
    });

    test('toPersianDigits localizes numbers', () {
      expect(toPersianDigits('24.7'), '۲۴٫۷');
      expect(toPersianDigits('0912'), '۰۹۱۲');
    });

    test('formatNumber drops a trailing .0', () {
      expect(formatNumber(80), '80');
      expect(formatNumber(80.5), '80.5');
    });

    test('formatBytes picks a readable unit', () {
      expect(formatBytes(512), '512 B');
      expect(formatBytes(1536), '1.5 KB');
      expect(formatBytes(2 * 1024 * 1024), '2.0 MB');
    });
  });

  group('matchesQuery', () {
    final ali = _athlete(1, 'علی کریمی', phone: '0912 345 6789', age: 25, weight: 80);
    final sara = _athlete(2, 'Sara Ahmadi', phone: '09351112233', age: 31, weight: 62.5);

    test('matches every field with Persian or English input', () {
      expect(matchesQuery(ali, 'علي'), isTrue);
      expect(matchesQuery(ali, '۰۹۱۲۳۴۵'), isTrue);
      expect(matchesQuery(ali, '09123456789'), isTrue);
      expect(matchesQuery(ali, '۲۵'), isTrue);
      expect(matchesQuery(ali, '80'), isTrue);
      expect(matchesQuery(sara, 'SARA'), isTrue);
      expect(matchesQuery(sara, '62.5'), isTrue);
    });

    test('requires every word to match some field', () {
      expect(matchesQuery(sara, 'sara 31'), isTrue);
      expect(matchesQuery(sara, 'sara 25'), isFalse);
    });

    test('an empty query matches everything', () {
      expect(matchesQuery(ali, '   '), isTrue);
    });
  });

  group('sortAthletes', () {
    final athletes = [
      _athlete(1, 'bob', age: 40, weight: 90),
      _athlete(2, 'Ali', age: 22),
      _athlete(3, 'Sara', weight: 60),
    ];

    List<int?> ids(List<Athlete> list) => list.map((a) => a.id).toList();

    test('sorts by name ignoring case', () {
      expect(ids(sortAthletes(athletes, SortField.name, ascending: true)), [2, 1, 3]);
      expect(ids(sortAthletes(athletes, SortField.name, ascending: false)), [3, 1, 2]);
    });

    test('sorts by age with missing values last in both directions', () {
      expect(ids(sortAthletes(athletes, SortField.age, ascending: true)), [2, 1, 3]);
      expect(ids(sortAthletes(athletes, SortField.age, ascending: false)), [1, 2, 3]);
    });

    test('sorts by weight with missing values last', () {
      expect(ids(sortAthletes(athletes, SortField.weight, ascending: true)), [3, 1, 2]);
      expect(ids(sortAthletes(athletes, SortField.weight, ascending: false)), [1, 3, 2]);
    });

    test('sorts by date added', () {
      expect(ids(sortAthletes(athletes, SortField.dateAdded, ascending: true)), [1, 2, 3]);
      expect(ids(sortAthletes(athletes, SortField.dateAdded, ascending: false)), [3, 2, 1]);
    });
  });
}
