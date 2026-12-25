import '../data/models.dart';
import 'text_utils.dart';

enum RecordSort { newest, oldest, title, weight }

bool matchesRecordQuery(Measurement record, String query) {
  final tokens = normalizeText(query).split(' ').where((token) => token.isNotEmpty);
  if (tokens.isEmpty) return true;

  final fields = [
    normalizeText(record.title),
    normalizeText(record.notes ?? ''),
    formatDate(record.recordedAt),
  ];
  return tokens.every((token) => fields.any((field) => field.contains(token)));
}

List<Measurement> sortRecords(Iterable<Measurement> records, RecordSort sort) {
  int byIdDesc(Measurement a, Measurement b) => (b.id ?? 0).compareTo(a.id ?? 0);

  int compare(Measurement a, Measurement b) {
    switch (sort) {
      case RecordSort.newest:
        return b.recordedAt.compareTo(a.recordedAt);
      case RecordSort.oldest:
        return a.recordedAt.compareTo(b.recordedAt);
      case RecordSort.title:
        return normalizeText(a.title).compareTo(normalizeText(b.title));
      case RecordSort.weight:
        final weightA = a[MeasureField.weight];
        final weightB = b[MeasureField.weight];
        if (weightA == null || weightB == null) return (weightA == null ? 1 : 0) - (weightB == null ? 1 : 0);
        return weightB.compareTo(weightA);
    }
  }

  return records.toList()
    ..sort((a, b) {
      final result = compare(a, b);
      return result != 0 ? result : byIdDesc(a, b);
    });
}
