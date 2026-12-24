/// The one status pill of the house (finesse pass D3, 23 Dec 2026).
///
/// Until this widget existed, the session screen and the catalog each
/// carried a private copy of "small lozenge with an icon and a label"
/// (`_Pill`, radius 20; `_MetaChip`, radius 10) with different metrics.
/// Status pills are display-only — they never take input — so they do
/// not use the interactive `Chip` family or its theme; they share this
/// single implementation instead, at radius 10.
library;

import 'package:korda/theme/chameleon_theme.dart';
import 'package:material_ui/material_ui.dart';

/// A small, non-interactive lozenge: icon + label on a recessed fill.
///
/// [emphasis] swaps the fill and border to the tradition's primary for
/// the one pill that carries the live state (e.g. the session counters).
/// [iconColor] tints just the icon — the catalog uses it for the bead
/// material's own colour and for the gold "custom" marker.
class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.icon,
    required this.label,
    this.emphasis = false,
    this.iconColor,
  });

  final IconData icon;
  final String label;
  final bool emphasis;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final profile = context.chameleon;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: emphasis
            ? profile.primary.withValues(alpha: 0.16)
            : profile.surfaceVariant.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: emphasis ? profile.primary : profile.divider,
          width: 0.7,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            icon,
            size: 14,
            color:
                iconColor ??
                (emphasis ? profile.primary : profile.onSurfaceMuted),
          ),
          const SizedBox(width: 5),
          // Flexible, or a long label (the Spanish reverse-on-loop string
          // is 38 characters) overflows the pill whenever the incoming
          // width is bounded — large text scales, narrow windows, the
          // golden tests' wide test font. Ellipsise instead.
          Flexible(
            child: Text(
              label,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                fontWeight: emphasis ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
