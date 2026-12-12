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
          instrumentName: 'Rosario / Chotki',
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
          unitName: 'Tehillim / Pasuk',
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
      LanguageCode.french: <TraditionType, _VocabRow>{
        TraditionType.hinduBuddhist: _VocabRow(
          traditionName: 'Hindoue / Bouddhiste',
          instrumentName: 'Japa Mala',
          unitName: 'Mantra / Soutra',
          sectionHeaderName: 'Bhava',
          goalName: 'Sadhana',
          terminalNodeName: 'Perle Gourou',
          countingUnit: 'perle',
          roundName: 'Tour',
        ),
        TraditionType.christian: _VocabRow(
          traditionName: 'Chrétienne',
          instrumentName: 'Rosaire / Tchotki',
          unitName: 'Prière / Aspiration',
          sectionHeaderName: 'Mystère',
          goalName: 'Neuvaine / Promesse',
          terminalNodeName: 'Croix / Tête',
          countingUnit: 'grain',
          roundName: 'Tour',
        ),
        TraditionType.islamic: _VocabRow(
          traditionName: 'Islamique',
          instrumentName: 'Tasbih / Misbaha',
          unitName: 'Dhikr / Doua',
          sectionHeaderName: 'Phase',
          goalName: 'Wird',
          terminalNodeName: 'Perle Al-Imam',
          countingUnit: 'perle',
          roundName: 'Tour',
        ),
        TraditionType.secularStoic: _VocabRow(
          traditionName: 'Stoïcienne / Laïque',
          instrumentName: 'Corde de concentration',
          unitName: 'Maxime',
          sectionHeaderName: 'Réflexion',
          goalName: 'Cycle / Habitude',
          terminalNodeName: 'Pierre angulaire',
          countingUnit: 'nœud',
          roundName: 'Tour',
        ),
        TraditionType.jewish: _VocabRow(
          traditionName: 'Juive',
          instrumentName: 'Corde de comptage / Tzitzit',
          unitName: 'Tehilim / Passouk',
          sectionHeaderName: 'Kavana / Degré',
          goalName: 'Tikkoun / Seder quotidien',
          terminalNodeName: 'Nœud Shamash',
          countingUnit: 'nœud',
          roundName: 'Tour',
        ),
      },
      LanguageCode.italian: <TraditionType, _VocabRow>{
        TraditionType.hinduBuddhist: _VocabRow(
          traditionName: 'Indù / Buddista',
          instrumentName: 'Japa Mala',
          unitName: 'Mantra / Sutra',
          sectionHeaderName: 'Bhava',
          goalName: 'Sadhana',
          terminalNodeName: 'Grano Guru',
          countingUnit: 'grano',
          roundName: 'Giro',
        ),
        TraditionType.christian: _VocabRow(
          traditionName: 'Cristiana',
          instrumentName: 'Rosario / Chotki',
          unitName: 'Preghiera / Giaculatoria',
          sectionHeaderName: 'Mistero',
          goalName: 'Novena / Promessa',
          terminalNodeName: 'Croce / Capo',
          countingUnit: 'grano',
          roundName: 'Giro',
        ),
        TraditionType.islamic: _VocabRow(
          traditionName: 'Islamica',
          instrumentName: 'Tasbih / Misbaha',
          unitName: 'Dhikr / Dua',
          sectionHeaderName: 'Fase',
          goalName: 'Wird',
          terminalNodeName: 'Grano Al-Imam',
          countingUnit: 'grano',
          roundName: 'Giro',
        ),
        TraditionType.secularStoic: _VocabRow(
          traditionName: 'Stoica / Laica',
          instrumentName: 'Corda di concentrazione',
          unitName: 'Massima',
          sectionHeaderName: 'Riflessione',
          goalName: 'Ciclo / Abitudine',
          terminalNodeName: 'Pietra angolare',
          countingUnit: 'nodo',
          roundName: 'Giro',
        ),
        TraditionType.jewish: _VocabRow(
          traditionName: 'Ebraica',
          instrumentName: 'Corda di conteggio / Tzitzit',
          unitName: 'Tehilim / Pasuk',
          sectionHeaderName: 'Kavanà / Grado',
          goalName: 'Tikkun / Seder quotidiano',
          terminalNodeName: 'Nodo Shamash',
          countingUnit: 'nodo',
          roundName: 'Giro',
        ),
      },
      LanguageCode.chinese: <TraditionType, _VocabRow>{
        TraditionType.hinduBuddhist: _VocabRow(
          traditionName: '印度教 / 佛教',
          instrumentName: '念珠 (Japa Mala)',
          unitName: '咒语 / 经文',
          sectionHeaderName: '情境 (Bhava)',
          goalName: '修行 (Sadhana)',
          terminalNodeName: '上师珠',
          countingUnit: '颗',
          roundName: '圈',
        ),
        TraditionType.christian: _VocabRow(
          traditionName: '基督教',
          instrumentName: '玫瑰经念珠 / Chotki',
          unitName: '祷文 / 短祷',
          sectionHeaderName: '奥迹',
          goalName: '九日敬礼 / 许愿',
          terminalNodeName: '十字架 / 首珠',
          countingUnit: '颗',
          roundName: '圈',
        ),
        TraditionType.islamic: _VocabRow(
          traditionName: '伊斯兰教',
          instrumentName: '泰斯比哈 / 米斯巴哈',
          unitName: '迪克尔 / 杜阿',
          sectionHeaderName: '阶段',
          goalName: '维尔德 (Wird)',
          terminalNodeName: '伊玛目珠',
          countingUnit: '颗',
          roundName: '圈',
        ),
        TraditionType.secularStoic: _VocabRow(
          traditionName: '斯多葛 / 世俗',
          instrumentName: '专注绳',
          unitName: '格言',
          sectionHeaderName: '反思',
          goalName: '循环 / 习惯',
          terminalNodeName: '基石',
          countingUnit: '结',
          roundName: '圈',
        ),
        TraditionType.jewish: _VocabRow(
          traditionName: '犹太教',
          instrumentName: '计数绳 / 塔利特流苏',
          unitName: '诗篇 / 经句',
          sectionHeaderName: '卡瓦纳 / 等级',
          goalName: '修复 / 日常秩序',
          terminalNodeName: '沙马什结',
          countingUnit: '结',
          roundName: '圈',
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

  /// *Japa Mala*, *Rosario / Chotki*, *Tasbih / Misbaha*, *Cuerda de Enfoque*.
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
    LanguageCode.french => 'Séance de $instrumentName',
    LanguageCode.italian => 'Sessione di $instrumentName',
    LanguageCode.chinese => '$instrumentName练习',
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
  static const String languageLabelFr = 'Français';
  static const String languageLabelIt = 'Italiano';
  static const String languageLabelZh = '中文';

  /// Resolves a multilingual literal through the same map mechanism (and
  /// the same fallback chain) as every [LocalizedText].
  String _t(String es, String en, String de, String fr, String it, String zh) =>
      LocalizedText(<String, String>{
        LanguageCode.spanish: es,
        LanguageCode.english: en,
        LanguageCode.german: de,
        LanguageCode.french: fr,
        LanguageCode.italian: it,
        LanguageCode.chinese: zh,
      }).resolve(languageCode);

  /// The vocabulary adapter for [tradition] in this language.
  TraditionVocabulary vocabularyFor(TraditionType tradition) =>
      TraditionVocabulary(languageCode: languageCode, tradition: tradition);

  /// Display name of a language code, in its own language.
  static String languageLabel(String code) =>
      switch (LanguageCode.normalize(code)) {
        LanguageCode.spanish => languageLabelEs,
        LanguageCode.german => languageLabelDe,
        LanguageCode.french => languageLabelFr,
        LanguageCode.italian => languageLabelIt,
        LanguageCode.chinese => languageLabelZh,
        _ => languageLabelEn,
      };

  // --- App / navigation ------------------------------------------------------

  String get appTitle => 'Korda';

  String get appTagline => _t(
    'Contador contemplativo de cuentas, 100 % sin conexión',
    'Contemplative bead counter, 100% offline',
    'Kontemplativer Perlenzähler, 100 % offline',
    'Compteur contemplatif de grains, 100 % hors ligne',
    'Contatore contemplativo di grani, 100% offline',
    '沉思计数珠,100%离线',
  );

  String get catalogTitle => _t(
    'Catálogo de instrumentos',
    'Instrument catalog',
    'Instrumentenkatalog',
    'Catalogue des instruments',
    'Catalogo degli strumenti',
    '法器目录',
  );

  String get catalogSubtitle => _t(
    'Instrumentos tradicionales listos para practicar',
    'Traditional instruments ready for practice',
    'Traditionelle Instrumente, bereit zur Praxis',
    'Instruments traditionnels prêts pour la pratique',
    'Strumenti tradizionali pronti per la pratica',
    '传统法器,随时修行',
  );

  String get builderTitle => _t(
    'Constructor de instrumentos',
    'Instrument builder',
    'Instrumentenbauer',
    "Créateur d'instruments",
    'Creatore di strumenti',
    '法器制作',
  );

  String get goalsTitle => _t(
    'Metas y compromisos',
    'Goals and commitments',
    'Ziele und Vorsätze',
    'Objectifs et engagements',
    'Obiettivi e impegni',
    '目标与承诺',
  );

  String get settingsTitle => _t(
    'Ajustes',
    'Settings',
    'Einstellungen',
    'Réglages',
    'Impostazioni',
    '设置',
  );

  String get sessionTitle => _t(
    'Sesión de contemplación',
    'Contemplation session',
    'Kontemplationssitzung',
    'Séance de contemplation',
    'Sessione di contemplazione',
    '沉思时段',
  );

  // --- Session actions -------------------------------------------------------

  String get advance =>
      _t('Avanzar', 'Advance', 'Weiter', 'Avancer', 'Avanti', '前进');

  String get stepBack =>
      _t('Retroceder', 'Step back', 'Zurück', 'Reculer', 'Indietro', '后退');

  String get pause => _t('Pausar', 'Pause', 'Pause', 'Pause', 'Pausa', '暂停');

  String get resume =>
      _t('Reanudar', 'Resume', 'Fortsetzen', 'Reprendre', 'Riprendi', '继续');

  String get restart => _t(
    'Reiniciar',
    'Restart',
    'Neu starten',
    'Recommencer',
    'Ricomincia',
    '重新开始',
  );

  String get newSession => _t(
    'Nueva sesión',
    'New session',
    'Neue Sitzung',
    'Nouvelle séance',
    'Nuova sessione',
    '新时段',
  );

  String get endSession => _t(
    'Terminar sesión',
    'End session',
    'Sitzung beenden',
    'Terminer la séance',
    'Termina sessione',
    '结束时段',
  );

  String get sessionComplete => _t(
    'Sesión completada',
    'Session complete',
    'Sitzung abgeschlossen',
    'Séance terminée',
    'Sessione completata',
    '时段完成',
  );

  String get roundComplete => _t(
    'Ronda completada',
    'Round complete',
    'Runde abgeschlossen',
    'Tour terminé',
    'Giro completato',
    '一圈完成',
  );

  String get pocketMode => _t(
    'Modo bolsillo (pantalla OLED negra)',
    'Pocket mode (OLED black screen)',
    'Taschenmodus (schwarzer OLED-Bildschirm)',
    'Mode poche (écran OLED noir)',
    'Modalità tasca (schermo OLED nero)',
    '口袋模式(OLED黑屏)',
  );

  String get exitPocketMode => _t(
    'Toca dos veces y mantén para salir',
    'Double tap and hold to exit',
    'Zweimal tippen und halten zum Beenden',
    'Touchez deux fois et maintenez pour quitter',
    'Tocca due volte e tieni premuto per uscire',
    '双击并长按退出',
  );

  String get mute =>
      _t('Silenciar', 'Mute', 'Stumm', 'Silencieux', 'Silenzia', '静音');

  String get unmute => _t(
    'Activar sonido',
    'Unmute',
    'Ton an',
    'Activer le son',
    'Attiva audio',
    '开启声音',
  );

  String get voiceCadence => _t(
    'Cadencia de voz (VAD)',
    'Voice cadence (VAD)',
    'Stimmkadenz (VAD)',
    'Cadence vocale (VAD)',
    'Cadenza vocale (VAD)',
    '语音节奏(VAD)',
  );

  String get autoPacer => _t(
    'Marcapasos automático',
    'Auto pacer',
    'Automatischer Schrittgeber',
    'Métronome automatique',
    'Metronomo automatico',
    '自动节拍器',
  );

  String get autoPacerInterval => _t(
    'Intervalo del marcapasos',
    'Auto pacer interval',
    'Intervall des Schrittgebers',
    'Intervalle du métronome',
    'Intervallo del metronomo',
    '节拍间隔',
  );

  String get sensitivity => _t(
    'Sensibilidad',
    'Sensitivity',
    'Empfindlichkeit',
    'Sensibilité',
    'Sensibilità',
    '灵敏度',
  );

  String get minSpeechDuration => _t(
    'Duración mínima de recitación',
    'Minimum recitation duration',
    'Mindestdauer der Rezitation',
    'Durée minimale de récitation',
    'Durata minima della recitazione',
    '最短诵念时长',
  );

  String get breathPause => _t(
    'Pausa de respiración',
    'Breath pause',
    'Atempause',
    'Pause respiratoire',
    'Pausa di respiro',
    '呼吸停顿',
  );

  String get calibrate =>
      _t('Calibrar', 'Calibrate', 'Kalibrieren', 'Calibrer', 'Calibra', '校准');

  String get listening => _t(
    'Escuchando',
    'Listening',
    'Hört zu',
    'Écoute en cours',
    'In ascolto',
    '聆听中',
  );

  String get textLayers => _t(
    'Capas de texto',
    'Text layers',
    'Textebenen',
    'Couches de texte',
    'Livelli di testo',
    '文本层',
  );

  String get originalScript => _t(
    'Texto original',
    'Original script',
    'Originaltext',
    'Texte original',
    'Testo originale',
    '原文',
  );

  String get transliteration => _t(
    'Transliteración',
    'Transliteration',
    'Transliteration',
    'Translittération',
    'Traslitterazione',
    '音译',
  );

  String get translation => _t(
    'Traducción',
    'Translation',
    'Übersetzung',
    'Traduction',
    'Traduzione',
    '译文',
  );

  String get meditationNote => _t(
    'Nota de meditación',
    'Meditation note',
    'Meditationsnotiz',
    'Note de méditation',
    'Nota di meditazione',
    '冥想注释',
  );

  String get fontSize => _t(
    'Tamaño de letra',
    'Font size',
    'Schriftgröße',
    'Taille de police',
    'Dimensione del carattere',
    '字体大小',
  );

  String get mystery =>
      _t('Misterio', 'Mystery', 'Geheimnis', 'Mystère', 'Mistero', '奥迹');

  String get weekdayMystery => _t(
    'Misterio del día',
    'Mystery of the day',
    'Geheimnis des Tages',
    'Mystère du jour',
    'Mistero del giorno',
    '今日奥迹',
  );

  String get reverseOnLoop => _t(
    'Invertir la marcha al cerrar la vuelta',
    'Reverse direction on loop',
    'Richtung am Schleifenschluss umkehren',
    'Inverser le sens à la fermeture de la boucle',
    'Inverti la direzione alla chiusura del giro',
    '闭环时反向',
  );

  String get reverseOnLoopHelp => _t(
    'Al llegar a la última cuenta no se cruza la cuenta del Gurú: el cordón '
        'gira 180 grados y la marcha se invierte.',
    'At the last bead the Guru bead is not crossed: the cord turns 180 '
        'degrees and traversal reverses.',
    'An der letzten Perle wird die Guru-Perle nicht überquert: Die Schnur '
        'dreht sich um 180 Grad und die Richtung kehrt sich um.',
    'À la dernière perle, on ne franchit pas la perle du Gourou : le '
        'cordon tourne de 180 degrés et le parcours s\u2019inverse.',
    'All\u2019ultimo grano non si attraversa il grano del Guru: il '
        'cordone ruota di 180 gradi e il percorso si inverte.',
    '在最后一颗珠子处不越过上师珠:绳子旋转180度,'
        '路径反转。',
  );

  String get topologyCircular => _t(
    'Cordón circular',
    'Circular loop',
    'Kreisförmige Schnur',
    'Cordon circulaire',
    'Cordone circolare',
    '环形绳',
  );

  String get topologyBranched => _t(
    'Rosario ramificado',
    'Branched rosary',
    'Verzweigter Rosenkranz',
    'Rosaire ramifié',
    'Rosario ramificato',
    '分枝玫瑰经',
  );

  String get material =>
      _t('Material', 'Material', 'Material', 'Matériau', 'Materiale', '材质');

  String get tradition => _t(
    'Tradición',
    'Tradition',
    'Tradition',
    'Tradition',
    'Tradizione',
    '传统',
  );

  String get beadsPerSection => _t(
    'Cuentas por sección',
    'Beads per section',
    'Perlen pro Abschnitt',
    'Grains par section',
    'Grani per sezione',
    '每节珠数',
  );

  String get sections =>
      _t('Secciones', 'Sections', 'Abschnitte', 'Sections', 'Sezioni', '节');

  String get sectionTitle => _t(
    'Título de la sección',
    'Section title',
    'Abschnittstitel',
    'Titre de la section',
    'Titolo della sezione',
    '节标题',
  );

  // --- Goals / settings / backup --------------------------------------------

  String get goalProgress => _t(
    'Progreso de la meta',
    'Goal progress',
    'Zielfortschritt',
    'Progression de l\u2019objectif',
    'Progresso dell\u2019obiettivo',
    '目标进度',
  );

  String get targetBeads => _t(
    'Cuentas objetivo',
    'Target beads',
    'Zielperlen',
    'Grains cibles',
    'Grani obiettivo',
    '目标珠数',
  );

  String get targetDays => _t(
    'Días objetivo',
    'Target days',
    'Zieltage',
    'Jours cibles',
    'Giorni obiettivo',
    '目标天数',
  );

  String get days => _t('días', 'days', 'Tage', 'jours', 'giorni', '天');

  String get accumulated => _t(
    'Acumulado',
    'Accumulated',
    'Gesammelt',
    'Accumulé',
    'Accumulato',
    '累计',
  );

  String get createGoal => _t(
    'Crear meta',
    'Create goal',
    'Ziel erstellen',
    'Créer un objectif',
    'Crea obiettivo',
    '创建目标',
  );

  String get history =>
      _t('Historial', 'History', 'Verlauf', 'Historique', 'Cronologia', '历史记录');

  String get noHistory => _t(
    'Todavía no hay sesiones registradas',
    'No sessions recorded yet',
    'Noch keine Sitzungen aufgezeichnet',
    'Aucune séance enregistrée pour le moment',
    'Nessuna sessione registrata finora',
    '暂无记录',
  );

  String get exportBackup => _t(
    'Exportar copia JSON',
    'Export JSON backup',
    'JSON-Sicherung exportieren',
    'Exporter la sauvegarde JSON',
    'Esporta backup JSON',
    '导出JSON备份',
  );

  String get importBackup => _t(
    'Importar copia JSON',
    'Import JSON backup',
    'JSON-Sicherung importieren',
    'Importer la sauvegarde JSON',
    'Importa backup JSON',
    '导入JSON备份',
  );

  String get copyToClipboard => _t(
    'Copiar al portapapeles',
    'Copy to clipboard',
    'In Zwischenablage kopieren',
    'Copier dans le presse-papiers',
    'Copia negli appunti',
    '复制到剪贴板',
  );

  String get pasteFromClipboard => _t(
    'Pegar desde el portapapeles',
    'Paste from clipboard',
    'Aus Zwischenablage einfügen',
    'Coller depuis le presse-papiers',
    'Incolla dagli appunti',
    '从剪贴板粘贴',
  );

  String get importSuccess => _t(
    'Copia importada correctamente',
    'Backup imported successfully',
    'Sicherung erfolgreich importiert',
    'Sauvegarde importée avec succès',
    'Backup importato correttamente',
    '备份导入成功',
  );

  String get importFailed => _t(
    'No se pudo importar la copia',
    'The backup could not be imported',
    'Die Sicherung konnte nicht importiert werden',
    'La sauvegarde n\u2019a pas pu être importée',
    'Impossibile importare il backup',
    '无法导入备份',
  );

  String get language =>
      _t('Idioma', 'Language', 'Sprache', 'Langue', 'Lingua', '语言');

  String get appearance => _t(
    'Apariencia',
    'Appearance',
    'Erscheinungsbild',
    'Apparence',
    'Aspetto',
    '外观',
  );

  String get hapticsEnabled =>
      _t('Vibración', 'Haptics', 'Vibration', 'Vibration', 'Vibrazione', '振动');

  String get audioEnabled => _t('Sonido', 'Audio', 'Ton', 'Son', 'Audio', '声音');

  String get about => _t(
    'Acerca de Korda',
    'About Korda',
    'Über Korda',
    'À propos de Korda',
    'Informazioni su Korda',
    '关于Korda',
  );

  String get save =>
      _t('Guardar', 'Save', 'Speichern', 'Enregistrer', 'Salva', '保存');

  String get cancel =>
      _t('Cancelar', 'Cancel', 'Abbrechen', 'Annuler', 'Annulla', '取消');

  String get delete =>
      _t('Eliminar', 'Delete', 'Löschen', 'Supprimer', 'Elimina', '删除');

  String get create =>
      _t('Crear', 'Create', 'Erstellen', 'Créer', 'Crea', '创建');

  String get custom => _t(
    'Personalizado',
    'Custom',
    'Benutzerdefiniert',
    'Personnalisé',
    'Personalizzato',
    '自定义',
  );

  String get emptyCatalog => _t(
    'No hay instrumentos disponibles',
    'No instruments available',
    'Keine Instrumente verfügbar',
    'Aucun instrument disponible',
    'Nessuno strumento disponibile',
    '暂无法器',
  );

  String get resumeSessionPrompt => _t(
    'Tienes una sesión sin terminar',
    'You have an unfinished session',
    'Du hast eine unvollendete Sitzung',
    'Tu as une séance inachevée',
    'Hai una sessione non terminata',
    '你有一个未完成的时段',
  );

  String get resumeSessionAction =>
      _t('Continuar', 'Continue', 'Fortsetzen', 'Continuer', 'Continua', '继续');

  String get beadCounter => _t(
    'Contador de cuentas',
    'Bead counter',
    'Perlenzähler',
    'Compteur de grains',
    'Contatore di grani',
    '计数珠',
  );

  String get sessionTotals => _t(
    'Totales de la sesión',
    'Session totals',
    'Sitzungsbilanz',
    'Totaux de la séance',
    'Totali della sessione',
    '时段总计',
  );

  // --- Interpolating helpers -------------------------------------------------

  /// `Ronda 3` / `Round 3` / `Runde 3` / `Tour 3`.
  String roundLabel(int round) => _t(
    'Ronda $round',
    'Round $round',
    'Runde $round',
    'Tour $round',
    'Giro $round',
    '第$round圈',
  );

  /// `Cuenta 42 de 108` / `Bead 42 of 108` / `Perle 42 von 108`.
  String beadOfLabel(int current, int total) => _t(
    'Cuenta $current de $total',
    'Bead $current of $total',
    'Perle $current von $total',
    'Grain $current sur $total',
    'Grano $current di $total',
    '第$current颗,共$total颗',
  );

  /// `Continuar en la cuenta 42 de 108` / `Resume at bead 42 of 108`.
  String resumeAtLabel(int bead, int total) => _t(
    'Continuar en la cuenta $bead de $total',
    'Resume at bead $bead of $total',
    'Weiter bei Perle $bead von $total',
    'Reprendre au grain $bead sur $total',
    'Riprendi dal grano $bead di $total',
    '从第$bead颗继续,共$total颗',
  );

  /// `Fase 2 de 3` / `Phase 2 of 3`.
  String phaseLabel(int index, int total) => _t(
    'Fase $index de $total',
    'Phase $index of $total',
    'Phase $index von $total',
    'Phase $index sur $total',
    'Fase $index di $total',
    '第$index阶段,共$total阶段',
  );

  /// `540 de 108.000` style goal read-out.
  String goalProgressLabel(int done, int target) => _t(
    '$done de $target',
    '$done of $target',
    '$done von $target',
    '$done sur $target',
    '$done di $target',
    '$done / $target',
  );

  /// `Día 4 de 9` / `Day 4 of 9` / `Tag 4 von 9` / `Jour 4 sur 9`.
  String dayLabel(int day, int total) => _t(
    'Día $day de $total',
    'Day $day of $total',
    'Tag $day von $total',
    'Jour $day sur $total',
    'Giorno $day di $total',
    '第$day天,共$total天',
  );
}
