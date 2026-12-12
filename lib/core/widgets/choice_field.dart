import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_exception.dart';
import '../theme/tokens.dart';
import 'inline_error.dart';

/// One option in a [ChoiceField]: the id the API wants and the text people see.
class Choice {
  const Choice(this.id, this.label);

  final String id;
  final String label;
}

/// A drop-down loaded from a list (categories, tax rates, ...).
/// The first option is "none" and sets the value to null.
/// While the list loads it says so; if loading fails it shows the error with Retry.
class ChoiceField extends StatelessWidget {
  const ChoiceField({
    super.key,
    required this.choices,
    required this.value,
    required this.onChanged,
    required this.onRetry,
    this.noneLabel = 'None',
  });

  final AsyncValue<List<Choice>> choices;
  final String? value;
  final ValueChanged<String?> onChanged;
  final VoidCallback onRetry;
  final String noneLabel;

  @override
  Widget build(BuildContext context) {
    return choices.when(
      loading: () => InputDecorator(
        decoration: const InputDecoration(),
        child: Text(
          'Loading…',
          style: Theme.of(context).textTheme.bodyLarge
              ?.copyWith(color: NtColors.muted),
        ),
      ),
      error: (error, _) => InlineError(
        message: error is ApiException ? error.message : error.toString(),
        onRetry: onRetry,
      ),
      data: (list) {
        // A value that is no longer in the list (deleted meanwhile) shows as none.
        final selected = list.any((c) => c.id == value) ? value : null;
        return InputDecorator(
          decoration: const InputDecoration(),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String?>(
              value: selected,
              isExpanded: true,
              items: [
                DropdownMenuItem<String?>(value: null, child: Text(noneLabel)),
                for (final choice in list)
                  DropdownMenuItem<String?>(
                    value: choice.id,
                    child: Text(choice.label, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: onChanged,
            ),
          ),
        );
      },
    );
  }
}
