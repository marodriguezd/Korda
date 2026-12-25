/// The one empty / loading / error message of the house (finesse pass
/// P9, 25 Dec 2026).
///
/// Until this widget existed, the catalog and the goals screen each
/// carried a private copy of "quiet centred note" (`_Message`,
/// `_Placeholder`) with the same job and two different shapes. They
/// share this single implementation instead, in the two sizes the app
/// actually needs: the full [EmptyMessage] for a whole screen area with
/// nothing in it, and [EmptyMessage.compact] for a note inside a
/// section or card.
library;

import 'package:korda/theme/chameleon_theme.dart';
import 'package:material_ui/material_ui.dart';

/// A muted icon-and-text note for an empty, loading or failed state.
///
/// The default constructor is the full variant: a centred column with a
/// large icon, for states that own a whole area of the screen (the
/// catalog with no instruments, a failed catalog load).
///
/// [EmptyMessage.compact] is the section variant: a left-aligned row
/// with a small icon, for notes inside a card or section (an empty
/// goals list, an unreadable history). With `busy: true` the icon
/// becomes a small progress spinner.
class EmptyMessage extends StatelessWidget {
  const EmptyMessage({super.key, required this.icon, required this.text})
    : compact = false,
      busy = false;

  const EmptyMessage.compact({super.key, required this.text, this.busy = false})
    : icon = Icons.info_outline,
      compact = true;

  final IconData icon;
  final String text;
  final bool busy;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final muted = context.chameleon.onSurfaceMuted;
    final style = Theme.of(context).textTheme.bodyMedium
        ?.copyWith(color: muted);
    if (compact) {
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
              Icon(icon, size: 16, color: muted),
            const SizedBox(width: 10),
            Expanded(child: Text(text, style: style)),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 16),
      child: Column(
        children: <Widget>[
          Icon(icon, size: 34, color: muted),
          const SizedBox(height: 10),
          Text(text, textAlign: TextAlign.center, style: style),
        ],
      ),
    );
  }
}
