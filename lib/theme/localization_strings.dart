/// Korda's **cultural terminology engine**.
///
/// The same underlying concept is named differently in every tradition. A goal
/// is a *Sadhana* to a Hindu practitioner, a *Novena* to a Catholic, a *Wird*
/// to a Muslim and a *Ciclo* to a Stoic. The `SequenceEngine` only ever deals
/// with nodes and rounds; every human-facing noun comes from here, in Spanish
/// and English.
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
  String get practiceLabel => languageCode == LanguageCode.spanish
      ? 'Sesión de $instrumentName'
      : '$instrumentName session';
}

/// All fixed UI copy in `es` and `en`, plus tradition vocabulary lookups.
///
/// `es` is the primary authoring language: every Spanish branch below is real
/// Spanish, never a copy of the English one.
class AppStrings {
  const AppStrings(this.languageCode);

  final String languageCode;

  /// The languages the app ships with, in switcher order.
  static const List<String> supportedLanguages = <String>[
    LanguageCode.spanish,
    LanguageCode.english,
  ];

  static const String languageLabelEs = 'Español';
  static const String languageLabelEn = 'English';

  bool get _isEs =>
      LanguageCode.normalize(languageCode) == LanguageCode.spanish;

  String _t(String es, String en) => _isEs ? es : en;

  /// The vocabulary adapter for [tradition] in this language.
  TraditionVocabulary vocabularyFor(TraditionType tradition) =>
      TraditionVocabulary(languageCode: languageCode, tradition: tradition);

  /// Display name of a language code, in its own language.
  static String languageLabel(String code) =>
      LanguageCode.normalize(code) == LanguageCode.spanish
      ? languageLabelEs
      : languageLabelEn;

  // --- App / navigation ------------------------------------------------------

  String get appTitle => 'Korda';

  String get appTagline => _t(
    'Contador contemplativo de cuentas, 100 % sin conexión',
    'Contemplative bead counter, 100% offline',
  );

  String get catalogTitle =>
      _t('Catálogo de instrumentos', 'Instrument catalog');

  String get catalogSubtitle => _t(
    'Instrumentos tradicionales listos para practicar',
    'Traditional instruments ready to practice',
  );

  String get builderTitle =>
      _t('Constructor de instrumentos', 'Instrument builder');

  String get goalsTitle => _t('Metas y compromisos', 'Goals and commitments');

  String get settingsTitle => _t('Ajustes', 'Settings');

  String get sessionTitle =>
      _t('Sesión de contemplación', 'Contemplation session');

  // --- Session actions -------------------------------------------------------

  String get advance => _t('Avanzar', 'Advance');

  String get stepBack => _t('Retroceder', 'Step back');

  String get pause => _t('Pausar', 'Pause');

  String get resume => _t('Reanudar', 'Resume');

  String get restart => _t('Reiniciar', 'Restart');

  String get newSession => _t('Nueva sesión', 'New session');

  String get endSession => _t('Terminar sesión', 'End session');

  String get sessionComplete => _t('Sesión completada', 'Session complete');

  String get roundComplete => _t('Ronda completada', 'Round complete');

  String get pocketMode => _t(
    'Modo bolsillo (pantalla OLED negra)',
    'Pocket mode (OLED black screen)',
  );

  String get exitPocketMode =>
      _t('Toca dos veces y mantén para salir', 'Double tap and hold to exit');

  String get mute => _t('Silenciar', 'Mute');

  String get unmute => _t('Activar sonido', 'Unmute');

  String get voiceCadence => _t('Cadencia de voz (VAD)', 'Voice cadence (VAD)');

  String get autoPacer => _t('Marcapasos automático', 'Auto pacer');

  String get autoPacerInterval =>
      _t('Intervalo del marcapasos', 'Auto pacer interval');

  String get sensitivity => _t('Sensibilidad', 'Sensitivity');

  String get minSpeechDuration =>
      _t('Duración mínima de recitación', 'Minimum recitation duration');

  String get breathPause => _t('Pausa de respiración', 'Breath pause');

  String get calibrate => _t('Calibrar', 'Calibrate');

  String get listening => _t('Escuchando', 'Listening');

  String get textLayers => _t('Capas de texto', 'Text layers');

  String get originalScript => _t('Texto original', 'Original script');

  String get transliteration => _t('Transliteración', 'Transliteration');

  String get translation => _t('Traducción', 'Translation');

  String get meditationNote => _t('Nota de meditación', 'Meditation note');

  String get fontSize => _t('Tamaño de letra', 'Font size');

  String get mystery => _t('Misterio', 'Mystery');

  String get weekdayMystery => _t('Misterio del día', 'Mystery of the day');

  String get reverseOnLoop =>
      _t('Invertir la marcha al cerrar la vuelta', 'Reverse direction on loop');

  String get reverseOnLoopHelp => _t(
    'Al llegar a la última cuenta no se cruza la cuenta del Gurú: el cordón '
        'gira 180 grados y la marcha se invierte.',
    'At the last bead the Guru bead is not crossed: the cord turns 180 '
        'degrees and traversal reverses.',
  );

  String get topologyCircular => _t('Cordón circular', 'Circular loop');

  String get topologyBranched => _t('Rosario ramificado', 'Branched rosary');

  String get material => _t('Material', 'Material');

  String get tradition => _t('Tradición', 'Tradition');

  String get beadsPerSection => _t('Cuentas por sección', 'Beads per section');

  String get sections => _t('Secciones', 'Sections');

  String get sectionTitle => _t('Título de la sección', 'Section title');

  // --- Goals / settings / backup --------------------------------------------

  String get goalProgress => _t('Progreso de la meta', 'Goal progress');

  String get targetBeads => _t('Cuentas objetivo', 'Target beads');

  String get targetDays => _t('Días objetivo', 'Target days');

  String get days => _t('días', 'days');

  String get accumulated => _t('Acumulado', 'Accumulated');

  String get createGoal => _t('Crear meta', 'Create goal');

  String get history => _t('Historial', 'History');

  String get noHistory =>
      _t('Todavía no hay sesiones registradas', 'No sessions recorded yet');

  String get exportBackup => _t('Exportar copia JSON', 'Export JSON backup');

  String get importBackup => _t('Importar copia JSON', 'Import JSON backup');

  String get copyToClipboard =>
      _t('Copiar al portapapeles', 'Copy to clipboard');

  String get pasteFromClipboard =>
      _t('Pegar desde el portapapeles', 'Paste from clipboard');

  String get importSuccess =>
      _t('Copia importada correctamente', 'Backup imported successfully');

  String get importFailed =>
      _t('No se pudo importar la copia', 'The backup could not be imported');

  String get language => _t('Idioma', 'Language');

  String get appearance => _t('Apariencia', 'Appearance');

  String get hapticsEnabled => _t('Vibración', 'Haptics');

  String get audioEnabled => _t('Sonido', 'Audio');

  String get about => _t('Acerca de Korda', 'About Korda');

  String get save => _t('Guardar', 'Save');

  String get cancel => _t('Cancelar', 'Cancel');

  String get delete => _t('Eliminar', 'Delete');

  String get create => _t('Crear', 'Create');

  String get custom => _t('Personalizado', 'Custom');

  String get emptyCatalog =>
      _t('No hay instrumentos disponibles', 'No instruments available');

  String get resumeSessionPrompt =>
      _t('Tienes una sesión sin terminar', 'You have an unfinished session');

  String get resumeSessionAction => _t('Continuar', 'Continue');

  String get beadCounter => _t('Contador de cuentas', 'Bead counter');

  String get sessionTotals => _t('Totales de la sesión', 'Session totals');

  // --- Interpolating helpers -------------------------------------------------

  /// `Ronda 3` / `Round 3`.
  String roundLabel(int round) => _t('Ronda $round', 'Round $round');

  /// `Cuenta 42 de 108` / `Bead 42 of 108`.
  String beadOfLabel(int current, int total) =>
      _t('Cuenta $current de $total', 'Bead $current of $total');

  /// `Continuar en la cuenta 42 de 108` / `Resume at bead 42 of 108`.
  String resumeAtLabel(int bead, int total) => _t(
    'Continuar en la cuenta $bead de $total',
    'Resume at bead $bead of $total',
  );

  /// `Fase 2 de 3` / `Phase 2 of 3`.
  String phaseLabel(int index, int total) =>
      _t('Fase $index de $total', 'Phase $index of $total');

  /// `540 de 108.000` style goal read-out.
  String goalProgressLabel(int done, int target) =>
      _t('$done de $target', '$done of $target');

  /// `Día 4 de 9` / `Day 4 of 9`.
  String dayLabel(int day, int total) =>
      _t('Día $day de $total', 'Day $day of $total');
}
