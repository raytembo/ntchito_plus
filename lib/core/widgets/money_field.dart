import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../form_utils.dart';

/// A box for an amount of money: numeric keyboard, digits and one dot only,
/// with the currency code in front. Read the value with double.tryParse.
class MoneyField extends StatelessWidget {
  const MoneyField({
    super.key,
    required this.controller,
    required this.currency,
    this.validator = validateAmount,
    this.helperText,
  });

  final TextEditingController controller;
  final String currency;
  final String? Function(String?) validator;

  /// A short hint shown under the box.
  final String? helperText;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
      textInputAction: TextInputAction.next,
      decoration: InputDecoration(
        prefixText: '$currency ',
        hintText: '0',
        helperText: helperText,
        helperMaxLines: 2,
      ),
      validator: validator,
    );
  }
}
