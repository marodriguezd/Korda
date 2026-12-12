/// Korda's **cultural terminology engine**.
///
/// The same underlying concept is named differently in every tradition. A goal
/// is a *Sadhana* to a Hindu practitioner, a *Novena* to a Catholic, a *Wird*
/// to a Muslim and a *Ciclo* to a Stoic. The `SequenceEngine` only ever deals
/// with nodes and rounds; every human-facing noun comes from here, in every
/// shipped language (see [LanguageCode.supported]).
///
/// Pure Dart — no Flutter import — so it is unit-testable on its own.
library;

import 'package:korda/domain/models/tradition_profile.dart';

/// One fully resolved vocabulary row (a single language × tradition).
class _VocabRow {
  const _VocabRow({
    required this.traditionName,
    required this.instrumentName,
    required this.unitName,
    required this.sectionHeaderName,
    required this.goalName,
    required this.terminalNodeName,
    required this.countingUnit,
    required this.roundName,
  });

  final String traditionName;
  final String instrumentName;
  final String unitName;
  final String sectionHeaderName;
  final String goalName;
  final String terminalNodeName;
  final String countingUnit;
  final String roundName;
}

const Map<String, Map<TraditionType, _VocabRow>> _kVocabulary =
    <String, Map<TraditionType, _VocabRow>>{
      LanguageCode.spanish: <TraditionType, _VocabRow>{
        TraditionType.hinduBuddhist: _VocabRow(
          traditionName: 'Hindú / Budista',
          instrumentName: 'Japa Mala',
          unitName: 'Mantra / Sutra',
          sectionHeaderName: 'Bhava',
          goalName: 'Sadhana',
          terminalNodeName: 'Cuenta Gurú',
          countingUnit: 'cuenta',
          roundName: 'Ronda',
        ),
        TraditionType.christian: _VocabRow(
          traditionName: 'Cristiana',
          instrumentName: 'Rosario / Cuerda',
          unitName: 'Oración / Jaculatoria',
          sectionHeaderName: 'Misterio',
          goalName: 'Novena / Promesa',
          terminalNodeName: 'Cruz / Cabeza',
          countingUnit: 'cuenta',
          roundName: 'Ronda',
        ),
        TraditionType.islamic: _VocabRow(
          traditionName: 'Islámica',
          instrumentName: 'Tasbih / Misbaha',
          unitName: 'Dhikr / Dua',
          sectionHeaderName: 'Fase',
          goalName: 'Wird',
          terminalNodeName: 'Cuenta Al-Imam',
          countingUnit: 'cuenta',
          roundName: 'Ronda',
        ),
        TraditionType.secularStoic: _VocabRow(
          traditionName: 'Estoica / Secular',
          instrumentName: 'Cuerda de Enfoque',
          unitName: 'Máxima',
          sectionHeaderName: 'Reflexión',
          goalName: 'Ciclo / Hábito',
          terminalNodeName: 'Piedra Angular',
          countingUnit: 'nudo',
          roundName: 'Ronda',
        ),
        TraditionType.jewish: _VocabRow(
          traditionName: 'Judaica',
          instrumentName: 'Cordón de Cómputo / Tzitzit',
          unitName: 'Tehilim / Pasuk',
          sectionHeaderName: 'Kavaná / Nivel',
          goalName: 'Tikkun / Seder Diario',
          terminalNodeName: 'Nudo Shamash',
          countingUnit: 'nudo',
          roundName: 'Ronda',
        ),
      },
      LanguageCode.english: <TraditionType, _VocabRow>{
        TraditionType.hinduBuddhist: _VocabRow(
          traditionName: 'Hindu / Buddhist',
          instrumentName: 'Japa Mala',
          unitName: 'Mantra / Sutra',
          sectionHeaderName: 'Bhava',
          goalName: 'Sadhana',
          terminalNodeName: 'Guru Bead',
          countingUnit: 'bead',
          roundName: 'Round',
        ),
        TraditionType.christian: _VocabRow(
          traditionName: 'Christian',
          instrumentName: 'Rosary / Chotki',
          unitName: 'Prayer / Aspiration',
          sectionHeaderName: 'Mystery',
          goalName: 'Novena / Promise',
          terminalNodeName: 'Cross / Head',
          countingUnit: 'bead',
          roundName: 'Round',
        ),
        TraditionType.islamic: _VocabRow(
          traditionName: 'Islamic',
          instrumentName: 'Tasbih / Misbaha',
          unitName: 'Dhikr / Dua',
          sectionHeaderName: 'Phase',
          goalName: 'Wird',
          terminalNodeName: 'Al-Imam Bead',
          countingUnit: 'bead',
          roundName: 'Round',
        ),
        TraditionType.secularStoic: _VocabRow(
          traditionName: 'Stoic / Secular',
          instrumentName: 'Focus Rope',
          unitName: 'Maxim',
          sectionHeaderName: 'Reflection',
          goalName: 'Cycle / Habit',
          terminalNodeName: 'Keystone',
          countingUnit: 'knot',
          roundName: 'Round',
        ),
        TraditionType.jewish: _VocabRow(
          traditionName: 'Jewish',
          instrumentName: 'Counting Cord / Tzitzit',
          unitName: 'Tehillim / Pasuk',
          sectionHeaderName: 'Kavanah / Ascent',
          goalName: 'Tikkun / Daily Seder',
          terminalNodeName: 'Shamash Knot',
          countingUnit: 'knot',
          roundName: 'Round',
        ),
      },
      LanguageCode.german: <TraditionType, _VocabRow>{
        TraditionType.hinduBuddhist: _VocabRow(
          traditionName: 'Hinduistisch / Buddhistisch',
          instrumentName: 'Japa-Mala',
          unitName: 'Mantra / Sutra',
          sectionHeaderName: 'Bhava',
          goalName: 'Sadhana',
          terminalNodeName: 'Guru-Perle',
          countingUnit: 'Perle',
          roundName: 'Runde',
        ),
        TraditionType.christian: _VocabRow(
          traditionName: 'Christlich',
          instrumentName: 'Rosenkranz / Chotki',
          unitName: 'Gebet / Stoßgebet',
          sectionHeaderName: 'Geheimnis',
          goalName: 'Novene / Versprechen',
          terminalNodeName: 'Kreuz / Kopf',
          countingUnit: 'Perle',
          roundName: 'Runde',
        ),
        TraditionType.islamic: _VocabRow(
          traditionName: 'Islamisch',
          instrumentName: 'Tasbih / Misbaha',
          unitName: 'Dhikr / Dua',
          sectionHeaderName: 'Phase',
          goalName: 'Wird',
          terminalNodeName: 'Al-Imam-Perle',
          countingUnit: 'Perle',
          roundName: 'Runde',
        ),
        TraditionType.secularStoic: _VocabRow(
          traditionName: 'Stoisch / Säkular',
          instrumentName: 'Fokusschnur',
          unitName: 'Maxime',
          sectionHeaderName: 'Reflexion',
          goalName: 'Zyklus / Gewohnheit',
          terminalNodeName: 'Schlussstein',
          countingUnit: 'Knoten',
          roundName: 'Runde',
        ),
        TraditionType.jewish: _VocabRow(
          traditionName: 'Jüdisch',
          instrumentName: 'Zählschnur / Zizit',
          unitName: 'Tehilim / Pasuk',
          sectionHeaderName: 'Kawwana / Stufe',
          goalName: 'Tikkun / Tägliche Ordnung',
          terminalNodeName: 'Schamasch-Knoten',
          countingUnit: 'Knoten',
          roundName: 'Runde',
        ),
      },
    };

/// Tradition-aware nouns for a single language.
class TraditionVocabulary {
  const TraditionVocabulary({
    required this.languageCode,
    required this.tradition,
  });

  final String languageCode;
  final TraditionType tradition;

  _VocabRow _row() {
    final languages =
        _kVocabulary[LanguageCode.normalize(languageCode)] ??
        _kVocabulary[LanguageCode.english];
    final row = languages?[tradition];
    if (row != null) return row;
    return _kVocabulary[LanguageCode.english]![TraditionType.hinduBuddhist]!;
  }

  /// *Hindú / Budista*, *Cristiana*, *Islámica*, *Estoica / Secular*.
  String get traditionName => _row().traditionName;

  /// *Japa Mala*, *Rosario / Cuerda*, *Tasbih / Misbaha*, *Cuerda de Enfoque*.
  String get instrumentName => _row().instrumentName;

  /// *Mantra / Sutra*, *Oración / Jaculatoria*, *Dhikr / Dua*, *Máxima*.
  String get unitName => _row().unitName;

  /// *Bhava*, *Misterio*, *Fase*, *Reflexión*, *Kavaná / Nivel*.
  String get sectionHeaderName => _row().sectionHeaderName;

  /// *Sadhana*, *Novena / Promesa*, *Wird*, *Ciclo / Hábito*, *Tikkun / Seder Diario*.
  String get goalName => _row().goalName;

  /// Name of the cord's terminal knot: *Cuenta Gurú*, *Cruz / Cabeza*,
  /// *Cuenta Al-Imam*, *Piedra Angular*, *Nudo Shamash*.
  String get terminalNodeName => _row().terminalNodeName;

  /// Singular noun for one counted touch: *cuenta*, *nudo*, *bead*, *knot*.
  String get countingUnit => _row().countingUnit;

  /// *Ronda* / *Round*.
  String get roundName => _row().roundName;

  /// `sesión de japa` style label used by the session header.
  String get practiceLabel => switch (LanguageCode.normalize(languageCode)) {
    LanguageCode.spanish => 'Sesión de $instrumentName',
    LanguageCode.german => '$instrumentName-Sitzung',
    _ => '$instrumentName session',
  };
}

/// All fixed UI copy in every shipped language, plus tradition vocabulary
/// lookups. Each language's branch is real, authored copy for that language,
/// never a copy of another one.
class AppStrings {
  const AppStrings(this.languageCode);

  final String languageCode;

  /// The languages the app ships with, in switcher order.
  static const List<String> supportedLanguages = LanguageCode.supported;

  static const String languageLabelEs = 'Español';
  static const String languageLabelEn = 'English';
  static const String languageLabelDe = 'Deutsch';

  /// Resolves a trilingual literal through the same map mechanism (and the
  /// same fallback chain) as every [LocalizedText].
  String _t(String es, String en, String de) => LocalizedText(<String, String>{
    LanguageCode.spanish: es,
    LanguageCode.english: en,
    LanguageCode.german: de,
  }).resolve(languageCode);

  /// The vocabulary adapter for [tradition] in this language.
  TraditionVocabulary vocabularyFor(TraditionType tradition) =>
      TraditionVocabulary(languageCode: languageCode, tradition: tradition);

  /// Display name of a language code, in its own language.
  static String languageLabel(String code) =>
      switch (LanguageCode.normalize(code)) {
        LanguageCode.spanish => languageLabelEs,
        LanguageCode.german => languageLabelDe,
        _ => languageLabelEn,
      };

  // --- App / navigation ------------------------------------------------------

  String get appTitle => 'Korda';

  String get appTagline => _t(
    'Contador contemplativo de cuentas, 100 % sin conexión',
    'Contemplative bead counter, 100% offline',
    'Kontemplativer Perlenzähler, 100 % offline',
  );

  String get catalogTitle => _t(
    'Catálogo de instrumentos',
    'Instrument catalog',
    'Instrumentenkatalog',
  );

  String get catalogSubtitle => _t(
    'Instrumentos tradicionales listos para practicar',
    'Traditional instruments ready to practice',
    'Traditionelle Instrumente, bereit zur Praxis',
  );

  String get builderTitle => _t(
    'Constructor de instrumentos',
    'Instrument builder',
    'Instrumentenbauer',
  );

  String get goalsTitle =>
      _t('Metas y compromisos', 'Goals and commitments', 'Ziele und Vorsätze');

  String get settingsTitle => _t('Ajustes', 'Settings', 'Einstellungen');

  String get sessionTitle => _t(
    'Sesión de contemplación',
    'Contemplation session',
    'Kontemplationssitzung',
  );

  // --- Session actions -------------------------------------------------------

  String get advance => _t('Avanzar', 'Advance', 'Weiter');

  String get stepBack => _t('Retroceder', 'Step back', 'Zurück');

  String get pause => _t('Pausar', 'Pause', 'Pause');

  String get resume => _t('Reanudar', 'Resume', 'Fortsetzen');

  String get restart => _t('Reiniciar', 'Restart', 'Neu starten');

  String get newSession => _t('Nueva sesión', 'New session', 'Neue Sitzung');

  String get endSession =>
      _t('Terminar sesión', 'End session', 'Sitzung beenden');

  String get sessionComplete =>
      _t('Sesión completada', 'Session complete', 'Sitzung abgeschlossen');

  String get roundComplete =>
      _t('Ronda completada', 'Round complete', 'Runde abgeschlossen');

  String get pocketMode => _t(
    'Modo bolsillo (pantalla OLED negra)',
    'Pocket mode (OLED black screen)',
    'Taschenmodus (schwarzer OLED-Bildschirm)',
  );

  String get exitPocketMode => _t(
    'Toca dos veces y mantén para salir',
    'Double tap and hold to exit',
    'Zweimal tippen und halten zum Beenden',
  );

  String get mute => _t('Silenciar', 'Mute', 'Stumm');

  String get unmute => _t('Activar sonido', 'Unmute', 'Ton an');

  String get voiceCadence =>
      _t('Cadencia de voz (VAD)', 'Voice cadence (VAD)', 'Stimmkadenz (VAD)');

  String get autoPacer =>
      _t('Marcapasos automático', 'Auto pacer', 'Automatischer Schrittgeber');

  String get autoPacerInterval => _t(
    'Intervalo del marcapasos',
    'Auto pacer interval',
    'Intervall des Schrittgebers',
  );

  String get sensitivity =>
      _t('Sensibilidad', 'Sensitivity', 'Empfindlichkeit');

  String get minSpeechDuration => _t(
    'Duración mínima de recitación',
    'Minimum recitation duration',
    'Mindestdauer der Rezitation',
  );

  String get breathPause =>
      _t('Pausa de respiración', 'Breath pause', 'Atempause');

  String get calibrate => _t('Calibrar', 'Calibrate', 'Kalibrieren');

  String get listening => _t('Escuchando', 'Listening', 'Hört zu');

  String get textLayers => _t('Capas de texto', 'Text layers', 'Textebenen');

  String get originalScript =>
      _t('Texto original', 'Original script', 'Originaltext');

  String get transliteration =>
      _t('Transliteración', 'Transliteration', 'Transliteration');

  String get translation => _t('Traducción', 'Translation', 'Übersetzung');

  String get meditationNote =>
      _t('Nota de meditación', 'Meditation note', 'Meditationsnotiz');

  String get fontSize => _t('Tamaño de letra', 'Font size', 'Schriftgröße');

  String get mystery => _t('Misterio', 'Mystery', 'Geheimnis');

  String get weekdayMystery =>
      _t('Misterio del día', 'Mystery of the day', 'Geheimnis des Tages');

  String get reverseOnLoop => _t(
    'Invertir la marcha al cerrar la vuelta',
    'Reverse direction on loop',
    'Richtung am Schleifenschluss umkehren',
  );

  String get reverseOnLoopHelp => _t(
    'Al llegar a la última cuenta no se cruza la cuenta del Gurú: el cordón '
        'gira 180 grados y la marcha se invierte.',
    'At the last bead the Guru bead is not crossed: the cord turns 180 '
        'degrees and traversal reverses.',
    'An der letzten Perle wird die Guru-Perle nicht überquert: Die Schnur '
        'dreht sich um 180 Grad und die Richtung kehrt sich um.',
  );

  String get topologyCircular =>
      _t('Cordón circular', 'Circular loop', 'Kreisförmige Schnur');

  String get topologyBranched =>
      _t('Rosario ramificado', 'Branched rosary', 'Verzweigter Rosenkranz');

  String get material => _t('Material', 'Material', 'Material');

  String get tradition => _t('Tradición', 'Tradition', 'Tradition');

  String get beadsPerSection =>
      _t('Cuentas por sección', 'Beads per section', 'Perlen pro Abschnitt');

  String get sections => _t('Secciones', 'Sections', 'Abschnitte');

  String get sectionTitle =>
      _t('Título de la sección', 'Section title', 'Abschnittstitel');

  // --- Goals / settings / backup --------------------------------------------

  String get goalProgress =>
      _t('Progreso de la meta', 'Goal progress', 'Zielfortschritt');

  String get targetBeads =>
      _t('Cuentas objetivo', 'Target beads', 'Zielperlen');

  String get targetDays => _t('Días objetivo', 'Target days', 'Zieltage');

  String get days => _t('días', 'days', 'Tage');

  String get accumulated => _t('Acumulado', 'Accumulated', 'Gesammelt');

  String get createGoal => _t('Crear meta', 'Create goal', 'Ziel erstellen');

  String get history => _t('Historial', 'History', 'Verlauf');

  String get noHistory => _t(
    'Todavía no hay sesiones registradas',
    'No sessions recorded yet',
    'Noch keine Sitzungen aufgezeichnet',
  );

  String get exportBackup => _t(
    'Exportar copia JSON',
    'Export JSON backup',
    'JSON-Sicherung exportieren',
  );

  String get importBackup => _t(
    'Importar copia JSON',
    'Import JSON backup',
    'JSON-Sicherung importieren',
  );

  String get copyToClipboard => _t(
    'Copiar al portapapeles',
    'Copy to clipboard',
    'In Zwischenablage kopieren',
  );

  String get pasteFromClipboard => _t(
    'Pegar desde el portapapeles',
    'Paste from clipboard',
    'Aus Zwischenablage einfügen',
  );

  String get importSuccess => _t(
    'Copia importada correctamente',
    'Backup imported successfully',
    'Sicherung erfolgreich importiert',
  );

  String get importFailed => _t(
    'No se pudo importar la copia',
    'The backup could not be imported',
    'Die Sicherung konnte nicht importiert werden',
  );

  String get language => _t('Idioma', 'Language', 'Sprache');

  String get appearance => _t('Apariencia', 'Appearance', 'Erscheinungsbild');

  String get hapticsEnabled => _t('Vibración', 'Haptics', 'Vibration');

  String get audioEnabled => _t('Sonido', 'Audio', 'Ton');

  String get about => _t('Acerca de Korda', 'About Korda', 'Über Korda');

  String get save => _t('Guardar', 'Save', 'Speichern');

  String get cancel => _t('Cancelar', 'Cancel', 'Abbrechen');

  String get delete => _t('Eliminar', 'Delete', 'Löschen');

  String get create => _t('Crear', 'Create', 'Erstellen');

  String get custom => _t('Personalizado', 'Custom', 'Benutzerdefiniert');

  String get emptyCatalog => _t(
    'No hay instrumentos disponibles',
    'No instruments available',
    'Keine Instrumente verfügbar',
  );

  String get resumeSessionPrompt => _t(
    'Tienes una sesión sin terminar',
    'You have an unfinished session',
    'Du hast eine unvollendete Sitzung',
  );

  String get resumeSessionAction => _t('Continuar', 'Continue', 'Fortsetzen');

  String get beadCounter =>
      _t('Contador de cuentas', 'Bead counter', 'Perlenzähler');

  String get sessionTotals =>
      _t('Totales de la sesión', 'Session totals', 'Sitzungsbilanz');

  // --- Interpolating helpers -------------------------------------------------

  /// `Ronda 3` / `Round 3` / `Runde 3`.
  String roundLabel(int round) =>
      _t('Ronda $round', 'Round $round', 'Runde $round');

  /// `Cuenta 42 de 108` / `Bead 42 of 108` / `Perle 42 von 108`.
  String beadOfLabel(int current, int total) => _t(
    'Cuenta $current de $total',
    'Bead $current of $total',
    'Perle $current von $total',
  );

  /// `Continuar en la cuenta 42 de 108` / `Resume at bead 42 of 108`.
  String resumeAtLabel(int bead, int total) => _t(
    'Continuar en la cuenta $bead de $total',
    'Resume at bead $bead of $total',
    'Weiter bei Perle $bead von $total',
  );

  /// `Fase 2 de 3` / `Phase 2 of 3`.
  String phaseLabel(int index, int total) => _t(
    'Fase $index de $total',
    'Phase $index of $total',
    'Phase $index von $total',
  );

  /// `540 de 108.000` style goal read-out.
  String goalProgressLabel(int done, int target) =>
      _t('$done de $target', '$done of $target', '$done von $target');

  /// `Día 4 de 9` / `Day 4 of 9` / `Tag 4 von 9`.
  String dayLabel(int day, int total) =>
      _t('Día $day de $total', 'Day $day of $total', 'Tag $day von $total');
}
