/// Goals (Sadhana / Novena / Wird / Hábito) + settings + JSON backup/restore.
///
/// Every label comes from `stringsProvider` / `vocabularyProvider`; the handful
/// of phrases the vocabulary does not cover are provided through [_label] in
/// every shipped language, so the screen is complete in all of them.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:korda/data/backup/json_portability_service.dart';
import 'package:korda/domain/models/instrument_template.dart';
import 'package:korda/domain/models/practice_goal.dart';
import 'package:korda/domain/models/session_state.dart';
import 'package:korda/domain/models/tradition_profile.dart';
import 'package:korda/presentation/providers/app_providers.dart';
import 'package:korda/presentation/screens/session_screen.dart';
import 'package:korda/theme/chameleon_theme.dart';
import 'package:korda/theme/localization_strings.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Picks the phrase for [languageCode] from a multilingual literal, through
/// the same [LocalizedText] fallback chain as everything else.
String _label(
  String languageCode,
  String es,
  String en,
  String de,
  String fr,
  String it,
  String zh,
) => LocalizedText(<String, String>{
  LanguageCode.spanish: es,
  LanguageCode.english: en,
  LanguageCode.german: de,
  LanguageCode.french: fr,
  LanguageCode.italian: it,
  LanguageCode.chinese: zh,
}).resolve(languageCode);

/// *Hindú / Budista*, *Cristiana*, *Islámica*, *Estoica / Secular*.
String _traditionName(String languageCode, TraditionType tradition) =>
    AppStrings(languageCode).vocabularyFor(tradition).traditionName;

/// The localized name of a catalog instrument, falling back to its id.
String _instrumentName(
  String languageCode,
  String instrumentId,
  List<InstrumentTemplate> catalog,
) {
  for (final template in catalog) {
    if (template.id == instrumentId) return template.name.resolve(languageCode);
  }
  return instrumentId;
}

/// Formats a section duration without pulling in `intl` (`3:07`).
String _durationLabel(CompletionLog log) {
  final seconds = log.durationSeconds;
  final minutes = seconds ~/ 60;
  final rest = seconds % 60;
  return '$minutes:${rest.toString().padLeft(2, '0')}';
}

/// The goals / settings / backup screen body.
///
/// It deliberately builds no `Scaffold` and no navigation bar: the app shell
/// owns those so the three destinations share one chrome.
class GoalsAndSettingsScreen extends ConsumerStatefulWidget {
  const GoalsAndSettingsScreen({super.key});

  @override
  ConsumerState<GoalsAndSettingsScreen> createState() =>
      _GoalsAndSettingsScreenState();
}

class _GoalsAndSettingsScreenState
    extends ConsumerState<GoalsAndSettingsScreen> {
  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 40),
      children: const <Widget>[
        _ResumeSessionBanner(),
        _GoalsSection(),
        _CreateGoalSection(),
        _BackupSection(),
        _HistorySection(),
        _SettingsSection(),
        _AboutFooter(),
      ],
    );
  }
}

// -----------------------------------------------------------------------------
// Shared chrome
// -----------------------------------------------------------------------------

/// A titled block with a hairline rule, used by every section below.
class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.child,
    this.icon,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final profile = context.chameleon;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 2),
            child: Row(
              children: <Widget>[
                if (icon != null) ...<Widget>[
                  Icon(icon, size: 18, color: profile.gold),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  child: Text(
                    title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      letterSpacing: 0.5,
                      color: profile.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (subtitle != null)
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 4),
              child: Text(
                subtitle!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: profile.onSurfaceMuted,
                ),
              ),
            ),
          const SizedBox(height: 6),
          child,
        ],
      ),
    );
  }
}

/// Centred, quiet placeholder for empty / loading / failed sections.
class _Placeholder extends StatelessWidget {
  const _Placeholder(this.message, {this.busy = false});

  final String message;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final profile = context.chameleon;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 18),
      child: Row(
        children: <Widget>[
          if (busy)
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else
            Icon(Icons.info_outline, size: 16, color: profile.onSurfaceMuted),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: profile.onSurfaceMuted),
            ),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// 1. Resume session banner
// -----------------------------------------------------------------------------

/// Offers `[Resume at Bead X/Y]` / `[Restart]` / `[End session]` whenever a
/// session survived the last app close.
class _ResumeSessionBanner extends ConsumerWidget {
  const _ResumeSessionBanner();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final snapshot = ref.watch(sessionProvider);
    if (snapshot == null) return const SizedBox.shrink();

    final strings = ref.watch(stringsProvider);
    final settings = ref.watch(settingsProvider);
    final lang = settings.languageCode;
    final profile = context.chameleon;

    final total = snapshot.template.nodeCount - 1;
    final bead = snapshot.state.currentNodeIndex;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(Icons.bookmark_outline, size: 18, color: profile.glow),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    strings.resumeSessionPrompt,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${snapshot.template.name.resolve(lang)} · '
              '${strings.resumeAtLabel(bead, total)}',
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: profile.onSurfaceMuted),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: <Widget>[
                FilledButton.icon(
                  icon: const Icon(Icons.play_arrow, size: 18),
                  label: Text(strings.resumeSessionAction),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const SessionScreen(),
                    ),
                  ),
                ),
                OutlinedButton.icon(
                  icon: const Icon(Icons.restart_alt, size: 18),
                  label: Text(strings.restart),
                  onPressed: () => ref.read(sessionProvider.notifier).restart(),
                ),
                TextButton.icon(
                  icon: const Icon(Icons.stop_circle_outlined, size: 18),
                  label: Text(strings.endSession),
                  onPressed: () => ref.read(sessionProvider.notifier).end(),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// 2. Goal tracker
// -----------------------------------------------------------------------------

/// Sadhana / Novena / Wird / Hábito tracker with progress bars.
class _GoalsSection extends ConsumerWidget {
  const _GoalsSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(stringsProvider);
    final vocabulary = ref.watch(vocabularyProvider);
    final goals = ref.watch(goalsProvider);

    return _Section(
      icon: Icons.flag_outlined,
      title: strings.goalsTitle,
      subtitle: vocabulary.goalName,
      child: goals.when(
        loading: () => _Placeholder(strings.goalsTitle, busy: true),
        error: (Object error, StackTrace stack) => _Placeholder(
          _label(
            ref.watch(settingsProvider).languageCode,
            'No se pudieron cargar las metas',
            'The goals could not be loaded',
            'Die Ziele konnten nicht geladen werden',
            'Les objectifs n’ont pas pu être chargés',
            'Impossibile caricare gli obiettivi',
            '无法加载目标',
          ),
        ),
        data: (List<PracticeGoal> items) {
          if (items.isEmpty) {
            return _Placeholder(
              _label(
                ref.watch(settingsProvider).languageCode,
                'Aún no hay metas. Crea una abajo.',
                'No goals yet. Create one below.',
                'Noch keine Ziele. Erstelle unten eines.',
                'Pas encore d’objectifs. Crées-en un ci-dessous.',
                'Ancora nessun obiettivo. Creane uno qui sotto.',
                '暂无目标。在下方创建一个。',
              ),
            );
          }
          return Column(
            children: <Widget>[for (final goal in items) _GoalCard(goal: goal)],
          );
        },
      ),
    );
  }
}

/// One commitment with its progress bar and quick manual adjustments.
class _GoalCard extends ConsumerWidget {
  const _GoalCard({required this.goal});

  final PracticeGoal goal;

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final strings = ref.read(stringsProvider);
    final lang = ref.read(settingsProvider).languageCode;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: Text(strings.delete),
        content: Text(
          '${goal.title.resolve(lang)}\n\n'
          '${_label(lang, 'Esta acción no se puede deshacer.', 'This cannot be undone.', 'Diese Aktion kann nicht rückgängig gemacht werden.', 'Cette action est irréversible.', 'Questa azione non può essere annullata.', '此操作无法撤销。')}',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(strings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(strings.delete),
          ),
        ],
      ),
    );
    if (confirmed ?? false) {
      await ref.read(goalsProvider.notifier).delete(goal.id);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final strings = ref.watch(stringsProvider);
    final vocabulary = ref.watch(vocabularyProvider);
    final catalog = ref.watch(catalogProvider).valueOrNull ?? const [];
    final lang = settings.languageCode;
    final profile = context.chameleon;

    final parts = <String>[
      if (goal.isCountBased)
        strings.goalProgressLabel(goal.accumulatedBeads, goal.targetTotalBeads),
      if (goal.isDayBased)
        strings.dayLabel(goal.completedDays, goal.targetDays),
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Text(
                    goal.title.resolve(lang),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (goal.isComplete)
                  Icon(Icons.check_circle, size: 20, color: profile.glow),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              '${_traditionName(lang, goal.tradition)} · '
              '${vocabulary.goalName} · '
              '${_instrumentName(lang, goal.instrumentId, catalog)}',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: profile.onSurfaceMuted),
            ),
            if (goal.note.isNotEmpty) ...<Widget>[
              const SizedBox(height: 6),
              Text(
                goal.note.resolve(lang),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: goal.progress,
                minHeight: 8,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              parts.isEmpty
                  ? _label(
                      lang,
                      'Sin objetivo definido',
                      'No target set',
                      'Kein Ziel festgelegt',
                      'Aucun objectif défini',
                      'Nessun obiettivo definito',
                      '未设定目标',
                    )
                  : parts.join('  ·  '),
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: profile.onSurfaceMuted),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: <Widget>[
                for (final step in const <int>[1, 10, 108])
                  ActionChip(
                    label: Text('+$step ${vocabulary.countingUnit}'),
                    onPressed: goal.isComplete
                        ? null
                        : () => ref
                              .read(goalsProvider.notifier)
                              .addBeads(goal.id, step),
                  ),
                ActionChip(
                  avatar: const Icon(Icons.event_available, size: 16),
                  label: Text(
                    _label(
                      lang,
                      'Marcar día',
                      'Mark day',
                      'Tag markieren',
                      'Marquer le jour',
                      'Segna il giorno',
                      '标记这一天',
                    ),
                  ),
                  onPressed: () => ref
                      .read(goalsProvider.notifier)
                      .save(goal.markDayCompleted(DateTime.now())),
                ),
                ActionChip(
                  avatar: const Icon(Icons.delete_outline, size: 16),
                  label: Text(strings.delete),
                  onPressed: () => _confirmDelete(context, ref),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// 3. Create goal
// -----------------------------------------------------------------------------

/// The create form: bilingual title/note, tradition, instrument and targets.
class _CreateGoalSection extends ConsumerStatefulWidget {
  const _CreateGoalSection();

  @override
  ConsumerState<_CreateGoalSection> createState() => _CreateGoalSectionState();
}

class _CreateGoalSectionState extends ConsumerState<_CreateGoalSection> {
  final TextEditingController _titleEs = TextEditingController();
  final TextEditingController _titleEn = TextEditingController();
  final TextEditingController _noteEs = TextEditingController();
  final TextEditingController _noteEn = TextEditingController();
  final TextEditingController _targetBeads = TextEditingController();
  final TextEditingController _targetDays = TextEditingController();

  TraditionType? _tradition;
  String? _instrumentId;
  bool _expanded = false;

  @override
  void dispose() {
    _titleEs.dispose();
    _titleEn.dispose();
    _noteEs.dispose();
    _noteEn.dispose();
    _targetBeads.dispose();
    _targetDays.dispose();
    super.dispose();
  }

  Future<void> _create(List<InstrumentTemplate> catalog) async {
    final strings = ref.read(stringsProvider);
    final lang = ref.read(settingsProvider).languageCode;
    final messenger = ScaffoldMessenger.of(context);

    final beads = int.tryParse(_targetBeads.text.trim()) ?? 0;
    final days = int.tryParse(_targetDays.text.trim()) ?? 0;
    if (beads <= 0 && days <= 0) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            _label(
              lang,
              'Indica al menos una meta de cuentas o de días.',
              'Set a bead target or a day target.',
              'Lege mindestens ein Perlen- oder Tagesziel fest.',
              'Définis au moins un objectif de grains ou de jours.',
              'Imposta almeno un obiettivo di grani o di giorni.',
              '至少设定一个珠数或天数目标。',
            ),
          ),
        ),
      );
      return;
    }

    final tradition = _tradition ?? ref.read(settingsProvider).tradition;
    var instrumentId = _instrumentId ?? '';
    if (instrumentId.isEmpty) {
      for (final template in catalog) {
        if (template.tradition == tradition) {
          instrumentId = template.id;
          break;
        }
      }
    }

    final fallback = _label(
      lang,
      'Meta sin título',
      'Untitled goal',
      'Ziel ohne Titel',
      'Objectif sans titre',
      'Obiettivo senza titolo',
      '无标题目标',
    );
    final esTitle = _titleEs.text.trim().isEmpty
        ? fallback
        : _titleEs.text.trim();
    final enTitle = _titleEn.text.trim().isEmpty
        ? esTitle
        : _titleEn.text.trim();

    final goal = PracticeGoal(
      id: 'goal_${DateTime.now().microsecondsSinceEpoch}',
      title: LocalizedText(<String, String>{'es': esTitle, 'en': enTitle}),
      tradition: tradition,
      instrumentId: instrumentId,
      targetTotalBeads: beads < 0 ? 0 : beads,
      targetDays: days < 0 ? 0 : days,
      createdAt: DateTime.now(),
      note: LocalizedText(<String, String>{
        'es': _noteEs.text.trim(),
        'en': _noteEn.text.trim(),
      }),
    );

    await ref.read(goalsProvider.notifier).save(goal);
    messenger.showSnackBar(SnackBar(content: Text(strings.createGoal)));

    _titleEs.clear();
    _titleEn.clear();
    _noteEs.clear();
    _noteEn.clear();
    _targetBeads.clear();
    _targetDays.clear();
    if (mounted) setState(() => _expanded = false);
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final strings = ref.watch(stringsProvider);
    final vocabulary = ref.watch(vocabularyProvider);
    final catalog = ref.watch(catalogProvider).valueOrNull ?? const [];
    final lang = settings.languageCode;
    final profile = context.chameleon;

    final tradition = _tradition ?? settings.tradition;
    final instruments = catalog
        .where((InstrumentTemplate t) => t.tradition == tradition)
        .toList(growable: false);
    final selectedInstrumentId =
        _instrumentId != null &&
            instruments.any((InstrumentTemplate t) => t.id == _instrumentId)
        ? _instrumentId
        : (instruments.isEmpty ? null : instruments.first.id);

    return _Section(
      icon: Icons.add_circle_outline,
      title: strings.createGoal,
      subtitle: vocabulary.goalName,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              TextButton.icon(
                onPressed: () => setState(() => _expanded = !_expanded),
                icon: Icon(
                  _expanded ? Icons.expand_less : Icons.expand_more,
                  size: 20,
                ),
                label: Text(
                  _expanded
                      ? strings.cancel
                      : '${strings.create} ${vocabulary.goalName}',
                ),
              ),
              if (_expanded) ...<Widget>[
                const SizedBox(height: 6),
                _Field(
                  controller: _titleEs,
                  label: _label(
                    lang,
                    'Título (español)',
                    'Title (Spanish)',
                    'Titel (Spanisch)',
                    'Titre (espagnol)',
                    'Titolo (spagnolo)',
                    '标题(西班牙语)',
                  ),
                  icon: Icons.title,
                ),
                _Field(
                  controller: _titleEn,
                  label: _label(
                    lang,
                    'Título (inglés)',
                    'Title (English)',
                    'Titel (Englisch)',
                    'Titre (anglais)',
                    'Titolo (inglese)',
                    '标题(英语)',
                  ),
                  icon: Icons.title,
                ),
                const SizedBox(height: 6),
                _DropdownRow(
                  label: strings.tradition,
                  value: tradition,
                  items: const <TraditionType>[...TraditionType.values],
                  labelOf: (TraditionType t) => _traditionName(lang, t),
                  onChanged: (TraditionType value) => setState(() {
                    _tradition = value;
                    _instrumentId = null;
                  }),
                  hint: _label(
                    lang,
                    'Sin opciones',
                    'No options',
                    'Keine Optionen',
                    'Aucune option',
                    'Nessuna opzione',
                    '无选项',
                  ),
                ),
                _DropdownRow(
                  label: vocabulary.instrumentName,
                  value: selectedInstrumentId,
                  items: instruments
                      .map((InstrumentTemplate t) => t.id)
                      .toList(growable: false),
                  labelOf: (String id) => _instrumentName(lang, id, catalog),
                  onChanged: (String value) =>
                      setState(() => _instrumentId = value),
                  hint: _label(
                    lang,
                    'Sin opciones',
                    'No options',
                    'Keine Optionen',
                    'Aucune option',
                    'Nessuna opzione',
                    '无选项',
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: _Field(
                        controller: _targetBeads,
                        label: strings.targetBeads,
                        icon: Icons.filter_9_plus,
                        numeric: true,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _Field(
                        controller: _targetDays,
                        label: strings.targetDays,
                        icon: Icons.calendar_month,
                        numeric: true,
                      ),
                    ),
                  ],
                ),
                _Field(
                  controller: _noteEs,
                  label: _label(
                    lang,
                    'Nota (español)',
                    'Note (Spanish)',
                    'Notiz (Spanisch)',
                    'Note (espagnol)',
                    'Nota (spagnolo)',
                    '备注(西班牙语)',
                  ),
                  icon: Icons.notes,
                  maxLines: 2,
                ),
                _Field(
                  controller: _noteEn,
                  label: _label(
                    lang,
                    'Nota (inglés)',
                    'Note (English)',
                    'Notiz (Englisch)',
                    'Note (anglais)',
                    'Nota (inglese)',
                    '备注(英语)',
                  ),
                  icon: Icons.notes,
                  maxLines: 2,
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton.icon(
                    icon: const Icon(Icons.check, size: 18),
                    label: Text(strings.createGoal),
                    style: FilledButton.styleFrom(
                      backgroundColor: profile.primary,
                    ),
                    onPressed: () => _create(catalog),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _label(
                    lang,
                    'Deja un objetivo en 0 para no usarlo. Con ambos, la meta '
                        'solo se completa al cumplir los dos.',
                    'Leave a target at 0 to ignore it. With both set, the goal '
                        'only completes when both are met.',
                    'Lass ein Ziel auf 0, um es zu ignorieren. Sind beide '
                        'gesetzt, ist das Ziel erst erfüllt, wenn beide '
                        'erreicht sind.',
                    'Laisse un objectif à 0 pour l’ignorer. Si les deux '
                        'sont définis, l’objectif n’est atteint que '
                        'lorsque les deux le sont.',
                    'Lascia un obiettivo a 0 per ignorarlo. Se sono '
                        'impostati entrambi, l’obiettivo si completa '
                        'solo quando entrambi sono raggiunti.',
                    '将某个目标设为0即忽略它。若两个都设定,'
                        '两个都达成才算完成。',
                  ),
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: profile.onSurfaceMuted),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// A labelled text input.
class _Field extends StatelessWidget {
  const _Field({
    required this.controller,
    required this.label,
    this.icon,
    this.numeric = false,
    this.maxLines = 1,
  });

  final TextEditingController controller;
  final String label;
  final IconData? icon;
  final bool numeric;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: numeric ? TextInputType.number : TextInputType.text,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: icon == null ? null : Icon(icon, size: 18),
          border: const OutlineInputBorder(),
          isDense: true,
        ),
      ),
    );
  }
}

/// A labelled dropdown built on [DropdownButton] (whose `value` is stable API)
/// wrapped in an [InputDecorator] so it matches [_Field].
class _DropdownRow<T> extends StatelessWidget {
  const _DropdownRow({
    required this.label,
    required this.value,
    required this.items,
    required this.labelOf,
    required this.onChanged,
    required this.hint,
  });

  final String label;
  final T? value;
  final List<T> items;
  final String Function(T value) labelOf;
  final ValueChanged<T> onChanged;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final enabled = items.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          isDense: true,
        ),
        child: DropdownButton<T>(
          value: enabled ? value : null,
          isExpanded: true,
          underline: const SizedBox.shrink(),
          hint: Text(hint),
          items: <DropdownMenuItem<T>>[
            for (final item in items)
              DropdownMenuItem<T>(
                value: item,
                child: Text(labelOf(item), overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: enabled
              ? (T? selected) {
                  if (selected != null) onChanged(selected);
                }
              : null,
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// 4. JSON backup & restore
// -----------------------------------------------------------------------------

/// Export to file / clipboard and import from file / clipboard.
class _BackupSection extends ConsumerWidget {
  const _BackupSection();

  Future<void> _exportToFile(BuildContext context, WidgetRef ref) async {
    final strings = ref.read(stringsProvider);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final directory = await getApplicationDocumentsDirectory();
      final file = await ref
          .read(jsonPortabilityProvider)
          .exportToFile(directory.path);
      messenger.showSnackBar(
        SnackBar(content: Text('${strings.exportBackup} · ${file.path}')),
      );
    } on Object catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(strings.importFailed)));
    }
  }

  Future<void> _copyToClipboard(BuildContext context, WidgetRef ref) async {
    final strings = ref.read(stringsProvider);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final json = await ref.read(jsonPortabilityProvider).exportToJson();
      await Clipboard.setData(ClipboardData(text: json));
      messenger.showSnackBar(SnackBar(content: Text(strings.copyToClipboard)));
    } on Object catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(strings.importFailed)));
    }
  }

  void _refreshAll(WidgetRef ref) {
    ref.invalidate(catalogProvider);
    ref.invalidate(prayerCatalogProvider);
    ref.invalidate(goalsProvider);
    ref.invalidate(historyProvider);
  }

  Future<void> _pasteFromClipboard(BuildContext context, WidgetRef ref) async {
    final strings = ref.read(stringsProvider);
    final lang = ref.read(settingsProvider).languageCode;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      final raw = data?.text ?? '';
      if (raw.trim().isEmpty) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              _label(
                lang,
                'El portapapeles está vacío.',
                'The clipboard is empty.',
                'Die Zwischenablage ist leer.',
                'Le presse-papiers est vide.',
                'Gli appunti sono vuoti.',
                '剪贴板为空。',
              ),
            ),
          ),
        );
        return;
      }
      final report = await ref
          .read(jsonPortabilityProvider)
          .importFromJson(raw);
      _refreshAll(ref);
      messenger.showSnackBar(
        SnackBar(
          content: Text('${strings.importSuccess} · ${report.totalRestored}'),
        ),
      );
    } on Object catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(strings.importFailed)));
    }
  }

  Future<void> _importFromFile(BuildContext context, WidgetRef ref) async {
    final strings = ref.read(stringsProvider);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final directory = await getApplicationDocumentsDirectory();
      final path = p.join(
        directory.path,
        JsonPortabilityService.defaultFileName,
      );
      final report = await ref
          .read(jsonPortabilityProvider)
          .importFromFile(path);
      _refreshAll(ref);
      messenger.showSnackBar(
        SnackBar(
          content: Text('${strings.importSuccess} · ${report.totalRestored}'),
        ),
      );
    } on Object catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(strings.importFailed)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final strings = ref.watch(stringsProvider);
    final profile = context.chameleon;
    const schemaVersion = JsonPortabilityService.schemaVersion;

    return _Section(
      icon: Icons.import_export,
      title: _label(
        settings.languageCode,
        'Copia de seguridad',
        'Backup',
        'Sicherung',
        'Sauvegarde',
        'Backup',
        '备份',
      ),
      subtitle: _label(
        settings.languageCode,
        'Formato JSON versionado (esquema $schemaVersion)',
        'Versioned JSON format (schema $schemaVersion)',
        'Versioniertes JSON-Format (Schema $schemaVersion)',
        'Format JSON versionné (schéma $schemaVersion)',
        'Formato JSON con versione (schema $schemaVersion)',
        '带版本的JSON格式(架构 $schemaVersion)',
      ),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                _label(
                  settings.languageCode,
                  'Todos tus instrumentos, metas, ajustes e historial en un '
                      'único archivo legible. Nunca sale del dispositivo.',
                  'All your instruments, goals, settings and history in one '
                      'readable file. It never leaves the device.',
                  'Alle deine Instrumente, Ziele, Einstellungen und dein '
                      'Verlauf in einer lesbaren Datei. Sie verlässt das '
                      'Gerät nie.',
                  'Tous tes instruments, objectifs, réglages et ton '
                      'historique dans un seul fichier lisible. Il ne '
                      'quitte jamais l’appareil.',
                  'Tutti i tuoi strumenti, obiettivi, impostazioni e la '
                      'cronologia in un unico file leggibile. Non lascia '
                      'mai il dispositivo.',
                  '你所有的法器、目标、设置和历史记录都在一个可读文件中。'
                      '它永不离开设备。',
                ),
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: profile.onSurfaceMuted),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  OutlinedButton.icon(
                    icon: const Icon(Icons.save_alt, size: 18),
                    label: Text(strings.exportBackup),
                    onPressed: () => _exportToFile(context, ref),
                  ),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.copy_all_outlined, size: 18),
                    label: Text(strings.copyToClipboard),
                    onPressed: () => _copyToClipboard(context, ref),
                  ),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.content_paste_go, size: 18),
                    label: Text(strings.pasteFromClipboard),
                    onPressed: () => _pasteFromClipboard(context, ref),
                  ),
                  FilledButton.icon(
                    icon: const Icon(Icons.restore, size: 18),
                    label: Text(strings.importBackup),
                    style: FilledButton.styleFrom(
                      backgroundColor: profile.primary,
                    ),
                    onPressed: () => _importFromFile(context, ref),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// 5. History
// -----------------------------------------------------------------------------

/// The most recent completed sessions.
class _HistorySection extends ConsumerWidget {
  const _HistorySection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final strings = ref.watch(stringsProvider);
    final vocabulary = ref.watch(vocabularyProvider);
    final catalog = ref.watch(catalogProvider).valueOrNull ?? const [];
    final history = ref.watch(historyProvider);
    final profile = context.chameleon;
    final lang = settings.languageCode;

    return _Section(
      icon: Icons.history,
      title: strings.history,
      child: history.when(
        loading: () => _Placeholder(strings.history, busy: true),
        error: (Object error, StackTrace stack) => _Placeholder(
          _label(
            lang,
            'No se pudo leer el historial',
            'History unavailable',
            'Verlauf nicht verfügbar',
            'Historique indisponible',
            'Cronologia non disponibile',
            '历史记录不可用',
          ),
        ),
        data: (List<CompletionLog> logs) {
          if (logs.isEmpty) return _Placeholder(strings.noHistory);
          final locale = MaterialLocalizations.of(context);
          return Card(
            child: Column(
              children: <Widget>[
                for (final log in logs)
                  ListTile(
                    dense: true,
                    leading: Icon(
                      Icons.spa_outlined,
                      size: 18,
                      color: profile.glow,
                    ),
                    title: Text(
                      _instrumentName(lang, log.instrumentId, catalog),
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      '${log.beadsCounted} ${vocabulary.countingUnit} · '
                      '${vocabulary.roundName} ${log.roundsCompleted} · '
                      '${_durationLabel(log)}',
                    ),
                    trailing: Text(
                      locale.formatShortDate(log.endedAt),
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: profile.onSurfaceMuted),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// 6. Settings
// -----------------------------------------------------------------------------

class _SettingsSection extends ConsumerWidget {
  const _SettingsSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final strings = ref.watch(stringsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    final vad = ref.watch(voiceCadenceConfigProvider);
    final lang = settings.languageCode;
    final profile = context.chameleon;

    return _Section(
      icon: Icons.tune,
      title: strings.settingsTitle,
      child: Column(
        children: <Widget>[
          Card(
            child: Column(
              children: <Widget>[
                ListTile(
                  leading: const Icon(Icons.translate),
                  title: Text(strings.language),
                ),
                // The six language names do not fit a ListTile trailing
                // slot: the SegmentedButton that used to sit there was
                // squeezed until the title wrapped letter by letter and
                // the labels broke mid-word ('Españ-ol', 'Deuts-ch') on
                // phone widths. Chips size to their content and wrap to
                // a second row instead — the same Wrap idiom the backup
                // actions in this screen already use.
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      for (final code in AppStrings.supportedLanguages)
                        ChoiceChip(
                          label: Text(AppStrings.languageLabel(code)),
                          selected: settings.languageCode == code,
                          onSelected: (_) => notifier.setLanguage(code),
                        ),
                    ],
                  ),
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.dark_mode_outlined),
                  title: Text(strings.appearance),
                  subtitle: Text(settings.darkMode ? 'Dark' : 'Light'),
                  value: settings.darkMode,
                  onChanged: notifier.setDarkMode,
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.volume_up_outlined),
                  title: Text(strings.audioEnabled),
                  value: settings.audioEnabled,
                  onChanged: notifier.setAudioEnabled,
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.vibration),
                  title: Text(strings.hapticsEnabled),
                  value: settings.hapticsEnabled,
                  onChanged: notifier.setHapticsEnabled,
                ),
              ],
            ),
          ),
          Card(
            child: Column(
              children: <Widget>[
                SwitchListTile(
                  secondary: const Icon(Icons.mic_none),
                  title: Text(strings.voiceCadence),
                  subtitle: Text(
                    _label(
                      lang,
                      'Cuenta una cuenta al terminar cada respiración.',
                      'Counts a bead at the end of each breath cycle.',
                      'Zählt eine Perle am Ende jedes Atemzyklus.',
                      'Compte un grain à la fin de chaque cycle respiratoire.',
                      'Conta un grano alla fine di ogni ciclo di respiro.',
                      '在每个呼吸周期结束时计一颗珠。',
                    ),
                  ),
                  value: settings.voiceCadenceEnabled,
                  onChanged: notifier.setVoiceCadenceEnabled,
                ),
                ListTile(
                  title: Text(strings.sensitivity),
                  subtitle: Text(
                    '${strings.minSpeechDuration}: ${vad.minSpeechMs} ms · '
                    '${strings.breathPause}: ${vad.pauseGapMs} ms · '
                    '${vad.dbThreshold.toStringAsFixed(0)} dB',
                  ),
                ),
                Slider(
                  value: settings.vadSensitivity,
                  divisions: 20,
                  label: '${(settings.vadSensitivity * 100).round()}%',
                  onChanged: notifier.setVadSensitivity,
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      _label(
                        lang,
                        'Sube la sensibilidad si recitas en silencio; bájala si '
                            'el ruido de fondo dispara cuentas.',
                        'Raise sensitivity if you recite quietly; lower it if '
                            'background noise triggers counts.',
                        'Erhöhe die Empfindlichkeit, wenn du leise '
                            'rezitierst; senke sie, wenn Hintergrundgeräusche '
                            'Perlen auslösen.',
                        'Augmente la sensibilité si tu récites en silence ; '
                            'baisse-la si le bruit de fond déclenche des '
                            'grains.',
                        'Alza la sensibilità se reciti in silenzio; '
                            'abbassala se il rumore di fondo fa scattare '
                            'i grani.',
                        '默念时调高灵敏度;背景噪音误触发时调低。',
                      ),
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: profile.onSurfaceMuted),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Card(
            child: Column(
              children: <Widget>[
                SwitchListTile(
                  secondary: const Icon(Icons.timer_outlined),
                  title: Text(strings.autoPacer),
                  value: settings.autoPacerEnabled,
                  onChanged: notifier.setAutoPacerEnabled,
                ),
                ListTile(
                  title: Text(strings.autoPacerInterval),
                  subtitle: Text('${settings.autoPacerSeconds} s'),
                ),
                Slider(
                  value: settings.autoPacerSeconds.toDouble().clamp(3, 120),
                  min: 3,
                  max: 120,
                  divisions: 39,
                  label: '${settings.autoPacerSeconds} s',
                  onChanged: (double value) =>
                      notifier.setAutoPacerSeconds(value.round()),
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.brightness_2_outlined),
                  title: Text(strings.pocketMode),
                  subtitle: Text(strings.exitPocketMode),
                  value: settings.pocketMode,
                  onChanged: notifier.setPocketMode,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Footer
// -----------------------------------------------------------------------------

class _AboutFooter extends ConsumerWidget {
  const _AboutFooter();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final strings = ref.watch(stringsProvider);
    final profile = context.chameleon;

    return Padding(
      padding: const EdgeInsets.only(top: 28),
      child: Column(
        children: <Widget>[
          Icon(Icons.circle, size: 18, color: profile.gold),
          const SizedBox(height: 8),
          Text(
            strings.appTitle,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 2),
          Text(
            strings.appTagline,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: profile.onSurfaceMuted),
          ),
          const SizedBox(height: 8),
          Text(
            _label(
              settings.languageCode,
              'Sin conexión, sin cuentas, sin telemetría. Tus cuentas se '
                  'guardan solo en este dispositivo.',
              'Offline, no accounts, no telemetry. Your counts live only on '
                  'this device.',
              'Offline, keine Konten, keine Telemetrie. Deine Zählungen '
                  'leben nur auf diesem Gerät.',
              'Hors ligne, sans comptes, sans télémétrie. Tes comptes '
                  'vivent uniquement sur cet appareil.',
              'Offline, senza account, senza telemetria. I tuoi conteggi '
                  'vivono solo su questo dispositivo.',
              '离线、无账户、无遥测。你的计数只存于此设备。',
            ),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: profile.onSurfaceMuted),
          ),
          const SizedBox(height: 18),
          Text(
            'Korda · schema ${JsonPortabilityService.schemaVersion}',
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: profile.onSurfaceMuted),
          ),
        ],
      ),
    );
  }
}
