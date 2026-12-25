import '../data/models.dart';
import 'text_utils.dart';

enum SortField { name, age, weight, dateAdded }

final _phoneSeparators = RegExp(r'[\s\-()]');

bool matchesQuery(Athlete athlete, String query) {
  final tokens = normalizeText(query).split(' ').where((token) => token.isNotEmpty);
  if (tokens.isEmpty) return true;

  final phone = normalizeText(athlete.phone ?? '');
  final fields = [
    normalizeText(athlete.fullName),
    phone,
    phone.replaceAll(_phoneSeparators, ''),
    if (athlete.age != null) '${athlete.age}',
    if (athlete.weightKg != null) formatNumber(athlete.weightKg!),
  ];
  return tokens.every((token) => fields.any((field) => field.contains(token)));
}

List<Athlete> sortAthletes(Iterable<Athlete> athletes, SortField field, {required bool ascending}) {
  Comparable<Object>? keyOf(Athlete athlete) => (switch (field) {
        SortField.name => normalizeText(athlete.fullName),
        SortField.age => athlete.age,
        SortField.weight => athlete.weightKg,
        SortField.dateAdded => athlete.createdAt.millisecondsSinceEpoch,
      }) as Comparable<Object>?;

  return athletes.toList()
    ..sort((a, b) {
      final keyA = keyOf(a);
      final keyB = keyOf(b);
      if (keyA == null && keyB == null) return (a.id ?? 0).compareTo(b.id ?? 0);
      if (keyA == null) return 1;
      if (keyB == null) return -1;
      final result = keyA.compareTo(keyB);
      if (result == 0) return (a.id ?? 0).compareTo(b.id ?? 0);
      return ascending ? result : -result;
    });
}
