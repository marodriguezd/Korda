/// The multi-layer prayer reader.
///
/// Shows a [PrayerContent] as stacked layers — original script (with correct
/// RTL handling), IAST/roman transliteration, ES/EN translation and the
/// bhava / mystery / Stoic meditation note — with quick chips to toggle each
/// layer and a font-size stepper. Layer visibility and font scale live in
/// [settingsProvider] so they persist across sessions.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:korda/domain/models/prayer_text.dart';
import 'package:korda/domain/models/tradition_profile.dart';
import 'package:korda/presentation/providers/app_providers.dart';
import 'package:korda/theme/localization_strings.dart';

/// The layered text reader used by the session screen.
class TextLayerReader extends ConsumerWidget {
  const TextLayerReader({
    super.key,
    this.content,
    this.sectionTitle,
    this.showToggles = true,
    this.compact = false,
  });

  /// The prayer currently seated on the bead. `null` while the catalog loads.
  final PrayerContent? content;

  /// e.g. *Misterio 3 · Dolorosos*, *Fase 2 · Alhamdulillah*, *Bhava*.
  final LocalizedText? sectionTitle;

  /// Hides the chip row for the collapsed mobile card.
  final bool showToggles;

  /// Tightens spacing for the mobile/compact layout.
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final strings = ref.watch(stringsProvider);
    final profile = ref.watch(chameleonProfileProvider);
    final theme = Theme.of(context);

    final scale = settings.fontScale;
    final layers = settings.visibleLayers;
    final prayer = content;
    final heading = sectionTitle;

    final bodyStyle = theme.textTheme.bodyLarge!.copyWith(
      fontSize: (compact ? 16 : 18) * scale,
      height: 1.55,
    );

    final children = <Widget>[];

    if (heading != null && heading.isNotEmpty) {
      children.add(
        Padding(
          padding: EdgeInsets.only(bottom: compact ? 6 : 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(Icons.local_florist_outlined, size: 15, color: profile.gold),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  heading.resolve(settings.languageCode),
                  style: theme.textTheme.labelMedium?.copyWith(
                    letterSpacing: 0.6,
                    fontWeight: FontWeight.w700,
                    color: profile.gold,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (prayer == null) {
      children.add(
        Text(
          strings.emptyCatalog,
          style: bodyStyle.copyWith(color: profile.onSurfaceMuted),
        ),
      );
      return _Frame(compact: compact, children: children);
    }

    children.add(
      Text(
        prayer.title.resolve(settings.languageCode),
        style: theme.textTheme.titleLarge?.copyWith(
          fontSize: (compact ? 19 : 22) * scale,
          fontWeight: FontWeight.w600,
          height: 1.25,
        ),
      ),
    );

    if (layers.contains(TextLayer.originalScript) && prayer.hasOriginalScript) {
      final script = prayer.originalScriptLanguage;
      children.add(
        Padding(
          padding: const EdgeInsets.only(top: 14),
          child: Directionality(
            textDirection: script.isRightToLeft
                ? TextDirection.rtl
                : TextDirection.ltr,
            child: Text(
              prayer.originalScript,
              style: bodyStyle.copyWith(
                fontSize: bodyStyle.fontSize! * 1.12,
                height: 1.9,
                fontWeight: FontWeight.w400,
                color: profile.onSurface,
              ),
            ),
          ),
        ),
      );
    }

    if (layers.contains(TextLayer.transliteration) &&
        prayer.hasTransliteration) {
      children.add(
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Text(
            prayer.transliteration,
            style: bodyStyle.copyWith(
              fontStyle: FontStyle.italic,
              color: profile.primary,
              height: 1.7,
            ),
          ),
        ),
      );
    }

    if (layers.contains(TextLayer.translation) && prayer.hasTranslation) {
      children.add(
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Text(
            prayer.translation.resolve(settings.languageCode),
            style: bodyStyle,
          ),
        ),
      );
    }

    if (layers.contains(TextLayer.meditationNote) && prayer.hasMeditationNote) {
      children.add(
        Padding(
          padding: const EdgeInsets.only(top: 16),
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            // Border colours must be uniform for a rounded box: the accent is
            // carried by the leading icon instead of a coloured left edge.
            decoration: BoxDecoration(
              color: profile.surfaceVariant.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: profile.divider, width: 0.6),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Icon(Icons.auto_awesome, size: 13, color: profile.glow),
                    const SizedBox(width: 6),
                    Text(
                      strings.meditationNote.toUpperCase(),
                      style: theme.textTheme.labelSmall?.copyWith(
                        letterSpacing: 1.1,
                        fontWeight: FontWeight.w700,
                        color: profile.onSurfaceMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  prayer.meditationNote.resolve(settings.languageCode),
                  style: bodyStyle.copyWith(
                    fontSize: (compact ? 14 : 15.5) * scale,
                    height: 1.6,
                    color: profile.onSurfaceMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (showToggles) {
      children.add(
        Padding(
          padding: const EdgeInsets.only(top: 16),
          child: _LayerChips(
            settings: settings,
            strings: strings,
            onToggle: (layer) =>
                ref.read(settingsProvider.notifier).toggleLayer(layer),
            onFontScale: (value) =>
                ref.read(settingsProvider.notifier).setFontScale(value),
          ),
        ),
      );
    }

    return _Frame(compact: compact, children: children);
  }
}

/// Shared padding so the compact and full layouts line up.
class _Frame extends StatelessWidget {
  const _Frame({required this.compact, required this.children});

  final bool compact;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: compact ? 4 : 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }
}

/// The `[Original] [Transliteration] [Translation] [Meditation]` chip row.
class _LayerChips extends StatelessWidget {
  const _LayerChips({
    required this.settings,
    required this.strings,
    required this.onToggle,
    required this.onFontScale,
  });

  final SettingsState settings;
  final AppStrings strings;
  final ValueChanged<TextLayer> onToggle;
  final ValueChanged<double> onFontScale;

  @override
  Widget build(BuildContext context) {
    final labels = <TextLayer, String>{
      TextLayer.originalScript: strings.originalScript,
      TextLayer.transliteration: strings.transliteration,
      TextLayer.translation: strings.translation,
      TextLayer.meditationNote: strings.meditationNote,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          strings.textLayers.toUpperCase(),
          style: Theme.of(context).textTheme.labelSmall
              ?.copyWith(letterSpacing: 1.1, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: <Widget>[
            for (final entry in labels.entries)
              FilterChip(
                label: Text(entry.value),
                selected: settings.isLayerVisible(entry.key),
                onSelected: (selected) => onToggle(entry.key),
                visualDensity: VisualDensity.compact,
              ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: <Widget>[
            Icon(
              Icons.format_size,
              size: 16,
              color: Theme.of(context).hintColor,
            ),
            const SizedBox(width: 6),
            Text(strings.fontSize),
            Expanded(
              child: Slider(
                value: settings.fontScale,
                min: 0.7,
                max: 1.8,
                divisions: 11,
                label: '${(settings.fontScale * 100).round()}%',
                onChanged: onFontScale,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
