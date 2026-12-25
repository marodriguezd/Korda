/// On-disk constants of the SQLite store, shared by the repository and
/// its collaborators (seed installation, row mapping) so the table names
/// live in exactly one place.
///
/// The layout is schema v2: localized text carries a `<field>_i18n`
/// JSON-map column next to the legacy `<field>_es`/`<field>_en` pair
/// (kept for downgrade safety). The format itself is frozen — see the
/// `CREATE TABLE` statements in the repository for the authoritative
/// columns.
library;

final class SqliteSchema {
  const SqliteSchema._();

  static const String tableInstruments = 'instruments';
  static const String tableBeadNodes = 'bead_nodes';
  static const String tablePrayerContents = 'prayer_contents';
  static const String tableSessionState = 'session_state';
  static const String tableGoals = 'goals';
  static const String tableCompletionLogs = 'completion_logs';
  static const String tableSettings = 'settings';

  static const String databaseFileName = 'korda.db';

  static const int schemaVersion = 2;

  static const String subDir = 'korda';
}
