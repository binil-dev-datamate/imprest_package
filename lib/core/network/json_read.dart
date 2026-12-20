/// Tolerant readers for contract JSON (numbers may arrive as int, double or
/// string; dates as `YYYY-MM-DD`; timestamps as ISO-8601 UTC).
double readDouble(dynamic value, [double fallback = 0]) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? fallback;
  return fallback;
}

double? readDoubleOrNull(dynamic value) => value == null ? null : readDouble(value);

int readInt(dynamic value, [int fallback = 0]) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

int? readIntOrNull(dynamic value) => value == null ? null : readInt(value);

String readString(dynamic value, [String fallback = '']) => value?.toString() ?? fallback;

String? readStringOrNull(dynamic value) => value?.toString();

bool readBool(dynamic value, [bool fallback = false]) {
  if (value is bool) return value;
  if (value is String) return value.toLowerCase() == 'true';
  return fallback;
}

/// `DateOnly` → local date at midnight.
DateTime? readDate(dynamic value) {
  if (value is! String || value.isEmpty) return null;
  final parsed = DateTime.tryParse(value);
  return parsed == null ? null : DateTime(parsed.year, parsed.month, parsed.day);
}

/// `DateTimeOffset` → local time.
DateTime? readTimestamp(dynamic value) {
  if (value is! String || value.isEmpty) return null;
  return DateTime.tryParse(value)?.toLocal();
}

List<Map<String, dynamic>> readList(dynamic value) {
  if (value is! List) return const [];
  return value.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
}

Map<String, dynamic> readMap(dynamic value) =>
    value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

/// Looks up an enum by its contract string; unknown strings map to [unknown]
/// so a new backend value never crashes the screen.
T readEnum<T extends Enum>(dynamic value, List<T> values, T unknown, String Function(T) wire) {
  final text = value?.toString();
  for (final v in values) {
    if (wire(v) == text) return v;
  }
  return unknown;
}
