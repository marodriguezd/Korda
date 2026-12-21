/// Catalog browser + custom instrument builder, plus the tradition switcher and
/// the weekday-driven Rosary mystery selector.
///
/// Owns no state outside itself: the tradition lives in [settingsProvider], the
/// instruments in [catalogProvider], and every user-visible string comes from
/// [stringsProvider] / [vocabularyProvider] so the whole screen re-localises and
/// re-themes reactively.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:korda/canvas/foreground_bead_painter.dart';
import 'package:korda/data/seeds/default_catalog_seeds.dart';
import 'package:korda/domain/models/bead_node.dart';
import 'package:korda/domain/models/instrument_template.dart';
import 'package:korda/domain/models/prayer_text.dart';
import 'package:korda/domain/models/tradition_profile.dart';
import 'package:korda/presentation/providers/app_providers.dart';
import 'package:korda/presentation/screens/session_screen.dart';
import 'package:korda/theme/chameleon_theme.dart';
import 'package:korda/theme/localization_strings.dart';

/// The seeded instrument that the weekday selector re-instantiates.
const String _kRosaryInstrumentId = 'rosary_catholic';

/// Catalog + builder. Hosted by the app shell, so it returns a body, not a
/// `Scaffold`.
class CatalogAndBuilderScreen extends ConsumerStatefulWidget {
  const CatalogAndBuilderScreen({super.key});

  @override
  ConsumerState<CatalogAndBuilderScreen> createState() =>
      _CatalogAndBuilderScreenState();
}

class _CatalogAndBuilderScreenState
    extends ConsumerState<CatalogAndBuilderScreen> {
  /// The mystery set the user explicitly picked, or `null` for "today's".
  RosaryMysterySet? _mysteryOverride;

  /// The mystery set currently displayed for the Rosary.
  RosaryMysterySet get _effectiveMystery =>
      _mysteryOverride ?? mysterySetForWeekday(DateTime.now().weekday);

  Future<void> _startSession(InstrumentTemplate template) async {
    final goalId = ref.read(activeGoalProvider)?.id;
    await ref
        .read(sessionProvider.notifier)
        .start(template: template, goalId: goalId);
    if (!mounted) return;
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const SessionScreen()));
  }

  /// Swaps the catalog's Rosary for one built with the selected mystery set.
  List<InstrumentTemplate> _withSelectedMystery(List<InstrumentTemplate> all) {
    final set = _effectiveMystery;
    final result = <InstrumentTemplate>[];
    var replaced = false;
    for (final template in all) {
      if (template.id == _kRosaryInstrumentId && !template.isCustom) {
        result.add(buildRosary(mysterySet: set));
        replaced = true;
      } else {
        result.add(template);
      }
    }
    if (!replaced && all.any((t) => t.tradition == TraditionType.christian)) {
      result.add(buildRosary(mysterySet: set));
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final strings = ref.watch(stringsProvider);
    final vocabulary = ref.watch(vocabularyProvider);
    final profile = ref.watch(chameleonProfileProvider);
    final catalog = ref.watch(catalogProvider);
    final languageCode = settings.languageCode;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: <Widget>[
        _TraditionSwitcher(
          selected: settings.tradition,
          languageCode: languageCode,
          onChanged: (tradition) =>
              ref.read(settingsProvider.notifier).setTradition(tradition),
        ),
        const SizedBox(height: 8),
        if (settings.tradition == TraditionType.christian)
          _RosaryMysteryPanel(
            selected: _effectiveMystery,
            languageCode: languageCode,
            onChanged: (set) => setState(() => _mysteryOverride = set),
          ),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    strings.catalogTitle,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  Text(
                    strings.catalogSubtitle,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: profile.onSurfaceMuted),
                  ),
                ],
              ),
            ),
            Chip(
              avatar: Icon(Icons.language, size: 16, color: profile.gold),
              label: Text(vocabulary.instrumentName),
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
        const SizedBox(height: 12),
        catalog.when(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: 48),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (error, _) => _Message(
            icon: Icons.error_outline,
            text: '${strings.emptyCatalog} ($error)',
          ),
          data: (all) {
            final instruments = _withSelectedMystery(all)
                .where((t) => t.tradition == settings.tradition)
                .toList(growable: false);
            if (instruments.isEmpty) {
              return _Message(
                icon: Icons.inbox_outlined,
                text: strings.emptyCatalog,
              );
            }
            return Column(
              children: <Widget>[
                for (final template in instruments)
                  _InstrumentCard(
                    template: template,
                    languageCode: languageCode,
                    vocabulary: vocabulary,
                    onOpen: () => _startSession(template),
                    onDelete: template.isCustom
                        ? () => _confirmDelete(template)
                        : null,
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 24),
        _CustomInstrumentBuilder(
          languageCode: languageCode,
          defaultTradition: settings.tradition,
        ),
      ],
    );
  }

  Future<void> _confirmDelete(InstrumentTemplate template) async {
    final strings = ref.read(stringsProvider);
    final controller = ref.read(catalogProvider.notifier);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(template.name.resolve(strings.languageCode)),
        content: Text(strings.delete),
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
    if (confirmed != true) return;
    await controller.delete(template.id);
  }
}

// -----------------------------------------------------------------------------
// Tradition switcher
// -----------------------------------------------------------------------------

class _TraditionSwitcher extends StatelessWidget {
  const _TraditionSwitcher({
    required this.selected,
    required this.languageCode,
    required this.onChanged,
  });

  final TraditionType selected;
  final String languageCode;
  final ValueChanged<TraditionType> onChanged;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings(languageCode);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: <Widget>[
        for (final tradition in TraditionType.values)
          ChoiceChip(
            avatar: Icon(
              _traditionIcon(tradition),
              size: 16,
              color: tradition == selected
                  ? Theme.of(context).colorScheme.onPrimaryContainer
                  : context.chameleon.onSurfaceMuted,
            ),
            label: Text(strings.vocabularyFor(tradition).traditionName),
            selected: tradition == selected,
            onSelected: (_) => onChanged(tradition),
          ),
      ],
    );
  }

  static IconData _traditionIcon(TraditionType tradition) {
    switch (tradition) {
      case TraditionType.hinduBuddhist:
        return Icons.spa_outlined;
      case TraditionType.christian:
        return Icons.church_outlined;
      case TraditionType.islamic:
        return Icons.mosque_outlined;
      case TraditionType.secularStoic:
        return Icons.psychology_outlined;
      case TraditionType.jewish:
        return Icons.menu_book_outlined;
    }
  }
}

// -----------------------------------------------------------------------------
// Rosary weekday mystery selector
// -----------------------------------------------------------------------------

class _RosaryMysteryPanel extends StatelessWidget {
  const _RosaryMysteryPanel({
    required this.selected,
    required this.languageCode,
    required this.onChanged,
  });

  final RosaryMysterySet selected;
  final String languageCode;
  final ValueChanged<RosaryMysterySet> onChanged;

  /// `DateTime` weekday numbers mapped to each mystery set.
  static const Map<RosaryMysterySet, List<int>> _weekdays =
      <RosaryMysterySet, List<int>>{
        RosaryMysterySet.joyful: <int>[DateTime.monday, DateTime.saturday],
        RosaryMysterySet.sorrowful: <int>[DateTime.tuesday, DateTime.friday],
        RosaryMysterySet.glorious: <int>[DateTime.wednesday, DateTime.sunday],
        RosaryMysterySet.luminous: <int>[DateTime.thursday],
      };

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings(languageCode);
    final profile = context.chameleon;
    final today = mysterySetForWeekday(DateTime.now().weekday);

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(Icons.auto_awesome, size: 16, color: profile.gold),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    strings.weekdayMystery,
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                ),
                Text(
                  selected.label.resolve(languageCode),
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: profile.gold,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                for (final set in RosaryMysterySet.values)
                  ChoiceChip(
                    label: Text(set.label.resolve(languageCode)),
                    selected: set == selected,
                    onSelected: (_) => onChanged(set),
                    avatar: set == today
                        ? Icon(Icons.today, size: 16, color: profile.gold)
                        : null,
                  ),
              ],
            ),
            const SizedBox(height: 10),
            // Which weekday maps to which set, rendered from the calendar
            // itself (numerals are locale-neutral) rather than invented copy.
            for (final set in RosaryMysterySet.values)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        set.label.resolve(languageCode),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                    Text(
                      _weekdays[set]!.join(' · '),
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: profile.onSurfaceMuted),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Instrument card
// -----------------------------------------------------------------------------

class _InstrumentCard extends StatelessWidget {
  const _InstrumentCard({
    required this.template,
    required this.languageCode,
    required this.vocabulary,
    required this.onOpen,
    this.onDelete,
  });

  final InstrumentTemplate template;
  final String languageCode;
  final TraditionVocabulary vocabulary;
  final VoidCallback onOpen;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings(languageCode);
    final profile = context.chameleon;
    final palette = BeadPalette.forMaterial(
      template.material,
      isDark: profile.isDark,
    );

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  // A live procedural preview of the instrument's material.
                  Container(
                    width: 26,
                    height: 26,
                    margin: const EdgeInsets.only(top: 2, right: 10),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: <Color>[
                          palette.highlight,
                          palette.base,
                          palette.shadow,
                        ],
                        stops: const <double>[0.0, 0.6, 1.0],
                      ),
                      border: Border.all(color: palette.divider, width: 0.6),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          template.name.resolve(languageCode),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        if (template.description.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              template.description.resolve(languageCode),
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: profile.onSurfaceMuted),
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (onDelete != null)
                    IconButton(
                      tooltip: strings.delete,
                      icon: const Icon(Icons.delete_outline, size: 20),
                      onPressed: onDelete,
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: <Widget>[
                  _MetaChip(
                    icon: Icons.circle,
                    label: _materialLabel(template.material),
                    color: palette.base,
                  ),
                  _MetaChip(
                    icon: template.isCircularLoop
                        ? Icons.loop
                        : Icons.account_tree_outlined,
                    label: template.isCircularLoop
                        ? strings.topologyCircular
                        : strings.topologyBranched,
                  ),
                  _MetaChip(
                    icon: Icons.tag,
                    label: '${template.nodeCount} ${vocabulary.countingUnit}',
                  ),
                  if (template.reverseOnLoop)
                    _MetaChip(
                      icon: Icons.swap_vert,
                      label: strings.reverseOnLoop,
                    ),
                  if (template.isCustom)
                    _MetaChip(
                      icon: Icons.build_outlined,
                      label: strings.custom,
                      color: profile.gold,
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

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.icon, required this.label, this.color});

  final IconData icon;
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final tint = color ?? context.chameleon.onSurfaceMuted;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: context.chameleon.surfaceVariant.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: context.chameleon.divider, width: 0.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 12, color: tint),
          const SizedBox(width: 5),
          // Flexible, or a long label (the Spanish reverse-on-loop string
          // is 38 characters) overflows the chip whenever the incoming
          // width is bounded — large text scales, narrow windows, the
          // golden tests' wide test font. Ellipsise instead.
          Flexible(
            child: Text(
              label,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }
}

/// Humanises a `BeadMaterial` enum name (`motherOfPearl` → `Mother of pearl`).
///
/// Materials are the one piece of catalog vocabulary the shared theme layer does
/// not yet expose, so this screen derives a display name from the enum itself
/// instead of inventing translated copy. Migrate this to
/// `TraditionVocabulary` when the theme layer grows material labels.
String _materialLabel(BeadMaterial material) {
  final buffer = StringBuffer();
  for (var i = 0; i < material.name.length; i++) {
    final char = material.name[i];
    if (i == 0) {
      buffer.write(char.toUpperCase());
    } else if (char.toUpperCase() == char && char.toLowerCase() != char) {
      buffer.write(' ${char.toLowerCase()}');
    } else {
      buffer.write(char);
    }
  }
  return buffer.toString();
}

class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 16),
      child: Column(
        children: <Widget>[
          Icon(icon, size: 34, color: context.chameleon.onSurfaceMuted),
          const SizedBox(height: 10),
          Text(
            text,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: context.chameleon.onSurfaceMuted),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Custom instrument builder
// -----------------------------------------------------------------------------

/// A composed template plus the prayer rows it references.
class _InstrumentDraft {
  const _InstrumentDraft({required this.template, required this.prayers});

  final InstrumentTemplate template;
  final List<PrayerContent> prayers;
}

class _CustomInstrumentBuilder extends ConsumerStatefulWidget {
  const _CustomInstrumentBuilder({
    required this.languageCode,
    required this.defaultTradition,
  });

  final String languageCode;
  final TraditionType defaultTradition;

  @override
  ConsumerState<_CustomInstrumentBuilder> createState() =>
      _CustomInstrumentBuilderState();
}

class _CustomInstrumentBuilderState
    extends ConsumerState<_CustomInstrumentBuilder> {
  final TextEditingController _nameEs = TextEditingController();
  final TextEditingController _nameEn = TextEditingController();
  final TextEditingController _original = TextEditingController();
  final TextEditingController _transliteration = TextEditingController();
  final TextEditingController _translationEs = TextEditingController();
  final TextEditingController _translationEn = TextEditingController();
  final TextEditingController _meditationEs = TextEditingController();
  final TextEditingController _meditationEn = TextEditingController();
  final TextEditingController _sectionTitleEs = TextEditingController();
  final TextEditingController _sectionTitleEn = TextEditingController();

  late TraditionType _tradition = widget.defaultTradition;
  BeadMaterial _material = BeadMaterial.rudraksha;
  InstrumentTopology _topology = InstrumentTopology.circularLoop;
  int _sections = 1;
  int _beadsPerSection = 33;
  bool _reverseOnLoop = false;
  bool _busy = false;

  @override
  void dispose() {
    for (final controller in <TextEditingController>[
      _nameEs,
      _nameEn,
      _original,
      _transliteration,
      _translationEs,
      _translationEn,
      _meditationEs,
      _meditationEn,
      _sectionTitleEs,
      _sectionTitleEn,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  bool get _canSave =>
      _nameEs.text.trim().isNotEmpty &&
      _nameEn.text.trim().isNotEmpty &&
      !_busy;

  /// Total nodes the current form will produce, for the live preview.
  int get _nodeCount {
    final counting = _sections * _beadsPerSection;
    if (_topology == InstrumentTopology.circularLoop) return 1 + counting;
    return 1 + counting + _sections;
  }

  _InstrumentDraft _compose() {
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final beadId = 'custom_${stamp}_bead';
    final headId = 'custom_${stamp}_head';
    final dividerId = 'custom_${stamp}_divider';

    final name = LocalizedText(<String, String>{
      'es': _nameEs.text.trim(),
      'en': _nameEn.text.trim(),
    });
    final sectionTitle = LocalizedText(<String, String>{
      'es': _sectionTitleEs.text.trim(),
      'en': _sectionTitleEn.text.trim(),
    });

    final prayers = <PrayerContent>[
      PrayerContent(
        id: beadId,
        title: name,
        originalScript: _original.text.trim(),
        transliteration: _transliteration.text.trim(),
        translation: LocalizedText(<String, String>{
          'es': _translationEs.text.trim(),
          'en': _translationEn.text.trim(),
        }),
        meditationNote: LocalizedText(<String, String>{
          'es': _meditationEs.text.trim(),
          'en': _meditationEn.text.trim(),
        }),
      ),
      PrayerContent(
        id: headId,
        title: name,
        translation: LocalizedText(<String, String>{
          'es': _translationEs.text.trim(),
          'en': _translationEn.text.trim(),
        }),
      ),
      PrayerContent(
        id: dividerId,
        title: sectionTitle.isEmpty ? name : sectionTitle,
      ),
    ];

    final nodes = <BeadNode>[];
    // `nodes.length` is always the next index, which keeps the
    // `nodes[i].index == i` invariant the test suite asserts.
    void add({
      required String id,
      required BeadNodeType type,
      required String prayer,
      LocalizedText? title,
      int beadNumber = 0,
      int subSection = 0,
    }) {
      nodes.add(
        BeadNode(
          index: nodes.length,
          id: id,
          nodeType: type,
          prayerContentId: prayer,
          sectionTitle: title,
          beadNumberInSubSection: beadNumber,
          visualRadiusScale: type.defaultRadiusScale,
          subSectionIndex: subSection,
        ),
      );
    }

    add(id: '${stamp}_head', type: BeadNodeType.headTerminal, prayer: headId);

    for (var section = 0; section < _sections; section++) {
      final title = sectionTitle.isEmpty ? null : sectionTitle;
      if (_topology == InstrumentTopology.branchedRosary) {
        add(
          id: '${stamp}_divider_$section',
          type: BeadNodeType.majorDivider,
          prayer: dividerId,
          title: title,
          beadNumber: 1,
          subSection: section,
        );
      }
      for (var within = 1; within <= _beadsPerSection; within++) {
        // On a circular cord, every section but the last closes on a spacer —
        // mirroring the tasbih's 33-bead phases.
        final isSpacer =
            _topology == InstrumentTopology.circularLoop &&
            _sections > 1 &&
            section < _sections - 1 &&
            within == _beadsPerSection;
        add(
          id: '${stamp}_s${section}_b$within',
          type: isSpacer
              ? BeadNodeType.majorDivider
              : BeadNodeType.standardBead,
          prayer: isSpacer ? dividerId : beadId,
          title: title,
          beadNumber: within,
          subSection: section,
        );
      }
    }

    final template = InstrumentTemplate(
      id: 'custom_$stamp',
      name: name,
      tradition: _tradition,
      material: _material,
      topology: _topology,
      reverseOnLoop:
          _topology == InstrumentTopology.circularLoop && _reverseOnLoop,
      isCustom: true,
      nodes: nodes,
    );

    return _InstrumentDraft(template: template, prayers: prayers);
  }

  Future<void> _save() async {
    final strings = ref.read(stringsProvider);
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.maybeOf(context);
    try {
      final draft = _compose();
      final problems = draft.template.validate();
      if (problems.isNotEmpty) {
        throw StateError(problems.first);
      }
      // Prayers must exist before the nodes that reference them.
      await ref
          .read(storageRepositoryProvider)
          .savePrayerContents(draft.prayers);
      ref.invalidate(prayerCatalogProvider);
      await ref.read(catalogProvider.notifier).save(draft.template);
      messenger?.showSnackBar(
        SnackBar(
          content: Text(draft.template.name.resolve(strings.languageCode)),
        ),
      );
    } on Object catch (_) {
      messenger?.showSnackBar(SnackBar(content: Text(strings.importFailed)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(stringsProvider);
    final profile = ref.watch(chameleonProfileProvider);

    return Card(
      margin: EdgeInsets.zero,
      child: ExpansionTile(
        leading: Icon(Icons.build_circle_outlined, color: profile.gold),
        title: Text(strings.builderTitle),
        subtitle: Text(
          '$_nodeCount ${strings.sections.toLowerCase()}',
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: profile.onSurfaceMuted),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
        children: <Widget>[
          TextField(
            controller: _nameEs,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(labelText: 'Nombre (ES)'),
          ),
          TextField(
            controller: _nameEn,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(labelText: 'Name (EN)'),
          ),
          const SizedBox(height: 12),
          _LabeledDropdown<TraditionType>(
            label: strings.tradition,
            value: _tradition,
            items: <DropdownMenuItem<TraditionType>>[
              for (final tradition in TraditionType.values)
                DropdownMenuItem<TraditionType>(
                  value: tradition,
                  child: Text(
                    AppStrings(strings.languageCode)
                        .vocabularyFor(tradition)
                        .traditionName,
                  ),
                ),
            ],
            onChanged: (value) => setState(() => _tradition = value),
          ),
          const SizedBox(height: 12),
          _LabeledDropdown<BeadMaterial>(
            label: strings.material,
            value: _material,
            items: <DropdownMenuItem<BeadMaterial>>[
              for (final material in BeadMaterial.values)
                DropdownMenuItem<BeadMaterial>(
                  value: material,
                  child: Row(
                    children: <Widget>[
                      Container(
                        width: 14,
                        height: 14,
                        margin: const EdgeInsets.only(right: 8),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: BeadPalette.forMaterial(
                            material,
                            isDark: profile.isDark,
                          ).base,
                        ),
                      ),
                      Text(_materialLabel(material)),
                    ],
                  ),
                ),
            ],
            onChanged: (value) => setState(() => _material = value),
          ),
          const SizedBox(height: 12),
          SegmentedButton<InstrumentTopology>(
            segments: <ButtonSegment<InstrumentTopology>>[
              ButtonSegment<InstrumentTopology>(
                value: InstrumentTopology.circularLoop,
                label: Text(strings.topologyCircular),
                icon: const Icon(Icons.loop, size: 16),
              ),
              ButtonSegment<InstrumentTopology>(
                value: InstrumentTopology.branchedRosary,
                label: Text(strings.topologyBranched),
                icon: const Icon(Icons.account_tree_outlined, size: 16),
              ),
            ],
            selected: <InstrumentTopology>{_topology},
            onSelectionChanged: (selection) =>
                setState(() => _topology = selection.first),
          ),
          const SizedBox(height: 8),
          _Stepper(
            label: strings.sections,
            value: _sections,
            min: 1,
            max: 12,
            onChanged: (value) => setState(() => _sections = value),
          ),
          _Stepper(
            label: strings.beadsPerSection,
            value: _beadsPerSection,
            min: 1,
            max: 108,
            onChanged: (value) => setState(() => _beadsPerSection = value),
          ),
          SwitchListTile(
            value: _reverseOnLoop,
            onChanged: _topology == InstrumentTopology.circularLoop
                ? (value) => setState(() => _reverseOnLoop = value)
                : null,
            title: Text(strings.reverseOnLoop),
            subtitle: Text(strings.reverseOnLoopHelp),
            contentPadding: EdgeInsets.zero,
          ),
          const Divider(),
          TextField(
            controller: _sectionTitleEs,
            decoration: InputDecoration(
              labelText: '${strings.sectionTitle} (ES)',
            ),
          ),
          TextField(
            controller: _sectionTitleEn,
            decoration: InputDecoration(
              labelText: '${strings.sectionTitle} (EN)',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _original,
            maxLines: 2,
            decoration: InputDecoration(labelText: strings.originalScript),
          ),
          TextField(
            controller: _transliteration,
            maxLines: 2,
            decoration: InputDecoration(labelText: strings.transliteration),
          ),
          TextField(
            controller: _translationEs,
            maxLines: 2,
            decoration: InputDecoration(
              labelText: '${strings.translation} (ES)',
            ),
          ),
          TextField(
            controller: _translationEn,
            maxLines: 2,
            decoration: InputDecoration(
              labelText: '${strings.translation} (EN)',
            ),
          ),
          TextField(
            controller: _meditationEs,
            maxLines: 2,
            decoration: InputDecoration(
              labelText: '${strings.meditationNote} (ES)',
            ),
          ),
          TextField(
            controller: _meditationEn,
            maxLines: 2,
            decoration: InputDecoration(
              labelText: '${strings.meditationNote} (EN)',
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  '$_nodeCount ${strings.beadCounter}',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: profile.onSurfaceMuted),
                ),
              ),
              FilledButton.icon(
                onPressed: _canSave ? _save : null,
                icon: _busy
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.add),
                label: Text(strings.create),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A labelled dropdown built from primitives so it does not depend on the
/// `DropdownButtonFormField.value` → `initialValue` rename.
class _LabeledDropdown<T> extends StatelessWidget {
  const _LabeledDropdown({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final String label;
  final T value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isExpanded: true,
          items: items,
          onChanged: (next) {
            if (next != null) onChanged(next);
          },
        ),
      ),
    );
  }
}

/// An integer stepper with a slider, clamped to `[min, max]`.
class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  /// `num.clamp` widens to `num`, so the bounds are applied explicitly.
  int _clamp(int raw) {
    if (raw < min) return min;
    if (raw > max) return max;
    return raw;
  }

  @override
  Widget build(BuildContext context) {
    final safe = _clamp(value);
    return Row(
      children: <Widget>[
        SizedBox(
          width: 120,
          child: Text(label, style: Theme.of(context).textTheme.bodySmall),
        ),
        Expanded(
          child: Slider(
            value: safe.toDouble(),
            min: min.toDouble(),
            max: max.toDouble(),
            divisions: max - min < 1 ? null : max - min,
            label: '$safe',
            onChanged: (raw) => onChanged(_clamp(raw.round())),
          ),
        ),
        SizedBox(
          width: 34,
          child: Text(
            '$safe',
            textAlign: TextAlign.end,
            style: Theme.of(context).textTheme.labelLarge,
          ),
        ),
      ],
    );
  }
}
