const _persianDigits = '۰۱۲۳۴۵۶۷۸۹';
const _arabicDigits = '٠١٢٣٤٥٦٧٨٩';
const _persianDecimalSeparator = '٫';

final _diacritics = RegExp('[ً-ٰٟ]');
final _invisibleMarks = RegExp(r'[\u200B-\u200F\u202A-\u202E\u2066-\u2069\uFEFF]');
final _whitespace = RegExp(r'\s+');
final _asciiNumber = RegExp(r'\d+(\.\d+)?');
final _plainNumber = RegExp(r'^\d+(\.\d+)?$');

String normalizeDigits(String input) {
  final buffer = StringBuffer();
  for (final rune in input.runes) {
    final char = String.fromCharCode(rune);
    final persian = _persianDigits.indexOf(char);
    final arabic = _arabicDigits.indexOf(char);
    if (persian >= 0) {
      buffer.write(persian);
    } else if (arabic >= 0) {
      buffer.write(arabic);
    } else {
      buffer.write(char);
    }
  }
  return buffer.toString();
}

String normalizeText(String input) => normalizeDigits(input)
    .replaceAll('ي', 'ی')
    .replaceAll('ى', 'ی')
    .replaceAll('ك', 'ک')
    .replaceAll(_diacritics, '')
    .replaceAll(_invisibleMarks, '')
    .replaceAll(_whitespace, ' ')
    .trim()
    .toLowerCase();

String toPersianDigits(String input) => input.replaceAllMapped(
      _asciiNumber,
      (match) => match[0]!
          .replaceAll('.', _persianDecimalSeparator)
          .replaceAllMapped(RegExp(r'\d'), (d) => _persianDigits[int.parse(d[0]!)]),
    );

double? parseLocalizedNumber(String input) {
  final text = normalizeDigits(input.trim())
      .replaceAll(_persianDecimalSeparator, '.')
      .replaceAll(',', '.')
      .replaceAll('،', '.');
  if (!_plainNumber.hasMatch(text)) return null;
  return double.parse(text);
}

String formatNumber(double value) =>
    value == value.truncateToDouble() ? value.toInt().toString() : value.toString();

String formatDate(DateTime value) {
  String twoDigits(int n) => n.toString().padLeft(2, '0');
  return '${value.year}/${twoDigits(value.month)}/${twoDigits(value.day)}';
}

String formatBytes(int bytes) {
  const units = ['KB', 'MB', 'GB'];
  if (bytes < 1024) return '$bytes B';
  var size = bytes / 1024;
  var unit = 0;
  while (size >= 1024 && unit < units.length - 1) {
    size /= 1024;
    unit++;
  }
  return '${size.toStringAsFixed(1)} ${units[unit]}';
}
