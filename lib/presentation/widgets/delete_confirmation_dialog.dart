/// The one delete-confirmation dialog of the house (finesse pass P9,
/// 25 Dec 2026).
///
/// Until this helper existed, the catalog and the goals screen each
/// built the same `showDialog` + [AlertDialog] skeleton — Cancel /
/// filled Delete — around their own title and body copy. They share
/// this single implementation instead; each caller still composes its
/// own [title] and [content] from its own strings, so what the dialog
/// says (and how it looks) is exactly what each screen says today.
library;

import 'package:korda/theme/localization_strings.dart';
import 'package:material_ui/material_ui.dart';

/// Asks "really delete?" with [title] and [content]; resolves to
/// whether the user confirmed. Dismissing the dialog counts as
/// cancelling.
Future<bool> showDeleteConfirmationDialog(
  BuildContext context, {
  required AppStrings strings,
  required String title,
  required String content,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      content: Text(content),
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
  return confirmed ?? false;
}
