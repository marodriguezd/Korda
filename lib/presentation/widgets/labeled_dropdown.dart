/// The one labelled dropdown of the house (finesse pass P9, 25 Dec 2026).
///
/// Until this widget existed, the catalog builder and the goals form each
/// carried a private copy of "labelled dropdown" (`_LabeledDropdown`,
/// `_DropdownRow`) with different metrics: one padded its content and
/// left the density alone, the other was dense, hid the underline and
/// knew about hints and the disabled state. They share this single
/// implementation instead — one set of metrics, the full feature set
/// (label, hint, disabled state) — at the cost of one screen's dropdowns
/// changing their padding slightly.
///
/// It is built from [InputDecorator] + [DropdownButton] primitives so it
/// does not depend on the `DropdownButtonFormField.value` →
/// `initialValue` rename, and so it matches the text fields beside it.
library;

import 'package:material_ui/material_ui.dart';

/// A dropdown with a floating label, an optional [hint] and a disabled
/// state.
///
/// The field is disabled — [value] cleared, [hint] shown, no menu —
/// whenever [onChanged] is null or [items] is empty, so a form can bind
/// it to a list that may legitimately be empty.
class LabeledDropdown<T> extends StatelessWidget {
  const LabeledDropdown({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
    this.hint,
  });

  final String label;
  final T? value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T>? onChanged;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final enabled = onChanged != null && items.isNotEmpty;
    return InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: enabled ? value : null,
          isExpanded: true,
          hint: hint == null ? null : Text(hint!),
          items: items,
          onChanged: enabled
              ? (next) {
                  if (next != null) onChanged!(next);
                }
              : null,
        ),
      ),
    );
  }
}
