/// Small helpers shared by form pages.

/// An empty box becomes null, so saving really clears an optional field.
String? emptyToNull(String text) {
  final trimmed = text.trim();
  return trimmed.isEmpty ? null : trimmed;
}

/// A number as typed in a box: 50000 not 50000.0, 1250.5 stays 1250.5.
/// Only for filling a form box. Never use it for arithmetic.
String numberText(double value) =>
    value == value.truncateToDouble() ? value.toInt().toString() : '$value';

/// Validator for an optional amount: empty is fine, otherwise a number of 0 or more.
String? validateAmount(String? value) {
  final text = (value ?? '').trim();
  if (text.isEmpty) return null;
  final number = double.tryParse(text);
  if (number == null || number < 0) return 'Enter a valid amount.';
  return null;
}
