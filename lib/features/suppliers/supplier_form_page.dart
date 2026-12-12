import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_exception.dart';
import '../../core/form_utils.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/error_view.dart';
import '../../core/widgets/field_block.dart';
import '../../core/widgets/inline_error.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/secondary_button.dart';
import 'supplier.dart';
import 'suppliers_providers.dart';

/// Create (id is null) or edit a supplier. Edit loads the supplier first and
/// shows every field, because the server replaces the whole supplier on save.
class SupplierFormPage extends ConsumerStatefulWidget {
  const SupplierFormPage({super.key, this.id});

  final String? id;

  @override
  ConsumerState<SupplierFormPage> createState() => _SupplierFormPageState();
}

class _SupplierFormPageState extends ConsumerState<SupplierFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _code = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  final _taxNumber = TextEditingController();
  final _terms = TextEditingController();
  final _currency = TextEditingController();
  bool _active = true;

  late bool _loading = widget.id != null;
  String? _loadError;
  bool _saving = false;
  ApiException? _error;

  bool get _isEdit => widget.id != null;

  @override
  void initState() {
    super.initState();
    if (_isEdit) _load();
  }

  @override
  void dispose() {
    for (final controller in [
      _name,
      _code,
      _email,
      _phone,
      _address,
      _taxNumber,
      _terms,
      _currency,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final supplier = await ref
          .read(suppliersRepositoryProvider)
          .get(widget.id!);
      if (!mounted) return;
      _fill(supplier);
      setState(() => _loading = false);
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _loadError = e.message;
          _loading = false;
        });
      }
    }
  }

  void _fill(Supplier supplier) {
    _name.text = supplier.name;
    _code.text = supplier.code ?? '';
    _email.text = supplier.email ?? '';
    _phone.text = supplier.phone ?? '';
    _address.text = supplier.address ?? '';
    _taxNumber.text = supplier.taxNumber ?? '';
    _terms.text = '${supplier.paymentTermsDays}';
    _currency.text = supplier.currency ?? '';
    _active = supplier.isActive;
  }

  Future<void> _submit() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final input = SupplierInput(
      code: emptyToNull(_code.text),
      name: _name.text.trim(),
      email: emptyToNull(_email.text),
      phone: emptyToNull(_phone.text),
      address: emptyToNull(_address.text),
      taxNumber: emptyToNull(_taxNumber.text),
      paymentTermsDays: int.tryParse(_terms.text.trim()) ?? 0,
      currency: emptyToNull(_currency.text)?.toUpperCase(),
      isActive: _active,
    );
    try {
      final repository = ref.read(suppliersRepositoryProvider);
      if (_isEdit) {
        await repository.update(widget.id!, input);
        ref.invalidate(supplierProvider(widget.id!));
      } else {
        await repository.create(input);
      }
      ref.invalidate(suppliersListProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Supplier saved.')));
      context.pop();
      return;
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e);
    } catch (e) {
      debugPrint('Saving a supplier failed unexpectedly: $e');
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

  @override
  Widget build(BuildContext context) {
    final title = _isEdit ? 'Edit supplier' : 'New supplier';
    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (_loadError != null) {
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: ErrorView(message: _loadError!, onRetry: _load),
      );
    }

    final error = _error;
    return Scaffold(
      appBar: AppBar(title: Text(title)),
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
                    validator: (v) =>
                        (v ?? '').trim().isEmpty ? 'Enter the name.' : null,
                  ),
                ),
                FieldBlock(
                  label: 'Code (optional)',
                  field: TextFormField(
                    controller: _code,
                    textInputAction: TextInputAction.next,
                  ),
                ),
                FieldBlock(
                  label: 'Phone (optional)',
                  field: TextFormField(
                    controller: _phone,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.next,
                  ),
                ),
                FieldBlock(
                  label: 'Email (optional)',
                  field: TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    validator: (v) {
                      final text = (v ?? '').trim();
                      if (text.isNotEmpty && !text.contains('@')) {
                        return 'Enter a valid email address.';
                      }
                      return null;
                    },
                  ),
                ),
                FieldBlock(
                  label: 'Address (optional)',
                  field: TextFormField(
                    controller: _address,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.next,
                  ),
                ),
                FieldBlock(
                  label: 'Tax number (optional)',
                  field: TextFormField(
                    controller: _taxNumber,
                    textInputAction: TextInputAction.next,
                  ),
                ),
                FieldBlock(
                  label: 'Payment terms (days)',
                  field: TextFormField(
                    controller: _terms,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(hintText: '0'),
                  ),
                ),
                FieldBlock(
                  label: 'Currency (optional)',
                  field: TextFormField(
                    controller: _currency,
                    textCapitalization: TextCapitalization.characters,
                    inputFormatters: [LengthLimitingTextInputFormatter(3)],
                    decoration: const InputDecoration(hintText: 'MWK'),
                  ),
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
                  label: _isEdit ? 'Save changes' : 'Create supplier',
                  loading: _saving,
                  onPressed: _submit,
                ),
                const SizedBox(height: NtSpace.s3),
                SecondaryButton(
                  label: 'Cancel',
                  onPressed: _saving ? null : () => context.pop(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
