/// Groups an Egyptian mobile as `+20 101 981 6854`. Anything else comes back
/// trimmed and unchanged: a Saudi number like `+966501234567` must not be
/// regrouped into `+96 650 123 4567`, and a clinic that sets a landline must
/// never read wrong.
String formatEgyptPhone(String raw) {
  final trimmed = raw.trim();
  if (!RegExp(r'^\+201[0125]\d{8}$').hasMatch(trimmed)) return trimmed;
  final digits = trimmed.substring(1);
  return '+${digits.substring(0, 2)} ${digits.substring(2, 5)} '
      '${digits.substring(5, 8)} ${digits.substring(8)}';
}

/// [value] wrapped so it keeps its own direction inside a line that runs the
/// other way: a number stays `+20 101 981 6854` in an Arabic row instead of
/// flipping around its `+`, and the rest of the row still reads right to left.
String isolateLtr(String value) => '\u2066$value\u2069';
