/// Lenient date parsing shared by the model `fromMap` factories.
///
/// Accepts every shape the persistence layer can hand back: a [DateTime]
/// already in hand, epoch milliseconds (SQLite integers), or an ISO-8601
/// string. Anything else yields `null` so callers can fall back.
DateTime? parseModelDate(Object? raw) {
  if (raw == null) return null;
  if (raw is DateTime) return raw;
  if (raw is int) return DateTime.fromMillisecondsSinceEpoch(raw);
  return DateTime.tryParse(raw.toString());
}
