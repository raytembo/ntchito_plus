import 'package:material_ui/material_ui.dart';

import '../format.dart';

/// A date box: tap to open the calendar, tap the x to clear. Empty is allowed.
class DateField extends StatelessWidget {
  const DateField({
    super.key,
    required this.value,
    required this.onChanged,
    this.hint = 'Choose a date',
  });

  final DateTime? value;
  final ValueChanged<DateTime?> onChanged;
  final String hint;

  Future<void> _pick(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: value ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    final date = value;
    return InkWell(
      onTap: () => _pick(context),
      child: InputDecorator(
        isEmpty: date == null,
        decoration: InputDecoration(
          hintText: hint,
          suffixIcon: date == null
              ? const Icon(Icons.calendar_today_outlined)
              : IconButton(
                  tooltip: 'Clear date',
                  icon: const Icon(Icons.close),
                  onPressed: () => onChanged(null),
                ),
        ),
        child: date == null
            ? null
            : Text(
                Dates.formatDate(Dates.toApiDate(date)),
                style: Theme.of(context).textTheme.bodyLarge,
              ),
      ),
    );
  }
}
