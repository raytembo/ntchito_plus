import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/form_utils.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/delete_button.dart';
import '../../../core/widgets/field_block.dart';
import '../../../core/widgets/inline_error.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/secondary_button.dart';
import 'tax_rate.dart';
import 'tax_rates_providers.dart';

/// Create a tax rate, or edit [initial] (the row the user tapped in the list).
class TaxRateFormPage extends ConsumerStatefulWidget {
  const TaxRateFormPage({super.key, this.initial});

  final TaxRate? initial;

  @override
  ConsumerState<TaxRateFormPage> createState() => _TaxRateFormPageState();
}

class _TaxRateFormPageState extends ConsumerState<TaxRateFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.initial?.name);
  late final _rate = TextEditingController(
    text: widget.initial == null ? '' : numberText(widget.initial!.rate),
  );
  late bool _default = widget.initial?.isDefault ?? false;
  late bool _active = widget.initial?.isActive ?? true;
  bool _saving = false;
  bool _deleting = false;
  ApiException? _error;

  bool get _isEdit => widget.initial != null;

  @override
  void dispose() {
    _name.dispose();
    _rate.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final input = TaxRateInput(
      name: _name.text.trim(),
      rate: double.parse(_rate.text.trim()),
      isDefault: _default,
      isActive: _active,
    );
    try {
      final repository = ref.read(taxRatesRepositoryProvider);
      if (_isEdit) {
        await repository.update(widget.initial!.id, input);
      } else {
        await repository.create(input);
      }
      ref.invalidate(taxRatesProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Tax rate saved.')));
      context.pop();
      return;
    } on ApiException catch (e) {
      // For example 409 when another tax rate is already the default.
      if (mounted) setState(() => _error = e);
    } catch (e) {
      debugPrint('Saving a tax rate failed unexpectedly: $e');
      if (mounted) {
        setState(
          () => _error = const ApiException(
            500,
            'The server had a problem. Try again in a moment.',
          ),
        );
      }
    }
    if (mounted) setState(() => _saving = false);
  }

  Future<void> _delete() async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Delete tax rate?',
      message:
          '${widget.initial!.name} will be removed. This cannot be undone.',
      confirmLabel: 'Delete tax rate',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    setState(() => _deleting = true);
    try {
      await ref.read(taxRatesRepositoryProvider).delete(widget.initial!.id);
      ref.invalidate(taxRatesProvider);
      if (mounted) context.pop();
      return;
    } on ApiException catch (e) {
      // For example 409 when the tax rate is used by a product.
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
    if (mounted) setState(() => _deleting = false);
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit tax rate' : 'New tax rate')),
      body: ListView(
        padding: const EdgeInsets.all(NtSpace.s4),
        children: [
          Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FieldBlock(
                  label: 'Name',
                  field: TextFormField(
                    controller: _name,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(hintText: 'VAT'),
                    validator: (v) =>
                        (v ?? '').trim().isEmpty ? 'Enter the name.' : null,
                  ),
                ),
                FieldBlock(
                  label: 'Rate (%)',
                  field: TextFormField(
                    controller: _rate,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                    ],
                    decoration: const InputDecoration(hintText: '16.5'),
                    validator: (v) {
                      final rate = double.tryParse((v ?? '').trim());
                      if (rate == null || rate < 0 || rate > 100) {
                        return 'Enter a rate between 0 and 100.';
                      }
                      return null;
                    },
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Default tax rate'),
                  subtitle: const Text('Only one tax rate can be the default.'),
                  value: _default,
                  onChanged: (value) => setState(() => _default = value),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Active'),
                  value: _active,
                  onChanged: (value) => setState(() => _active = value),
                ),
                const SizedBox(height: NtSpace.s4),
                if (error != null)
                  InlineError(
                    message: error.message,
                    onRetry: error.isNetwork && !_saving ? _submit : null,
                  ),
                PrimaryButton(
                  label: _isEdit ? 'Save changes' : 'Create tax rate',
                  loading: _saving,
                  onPressed: _submit,
                ),
                const SizedBox(height: NtSpace.s3),
                SecondaryButton(
                  label: 'Cancel',
                  onPressed: _saving ? null : () => context.pop(),
                ),
                if (_isEdit) ...[
                  const SizedBox(height: NtSpace.s3),
                  DeleteButton(
                    label: 'Delete tax rate',
                    busy: _deleting,
                    onPressed: _delete,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
