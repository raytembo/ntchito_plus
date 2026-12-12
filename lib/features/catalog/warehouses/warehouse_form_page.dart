import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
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
import 'warehouse.dart';
import 'warehouses_providers.dart';

/// Create a warehouse, or edit [initial] (the row the user tapped in the list).
class WarehouseFormPage extends ConsumerStatefulWidget {
  const WarehouseFormPage({super.key, this.initial});

  final Warehouse? initial;

  @override
  ConsumerState<WarehouseFormPage> createState() => _WarehouseFormPageState();
}

class _WarehouseFormPageState extends ConsumerState<WarehouseFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final _code = TextEditingController(text: widget.initial?.code);
  late final _name = TextEditingController(text: widget.initial?.name);
  late final _address = TextEditingController(text: widget.initial?.address);
  late bool _default = widget.initial?.isDefault ?? false;
  late bool _active = widget.initial?.isActive ?? true;
  bool _saving = false;
  bool _deleting = false;
  ApiException? _error;

  bool get _isEdit => widget.initial != null;

  @override
  void dispose() {
    _code.dispose();
    _name.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final input = WarehouseInput(
      code: _code.text.trim(),
      name: _name.text.trim(),
      address: emptyToNull(_address.text),
      isDefault: _default,
      isActive: _active,
    );
    try {
      final repository = ref.read(warehousesRepositoryProvider);
      if (_isEdit) {
        await repository.update(widget.initial!.id, input);
      } else {
        await repository.create(input);
      }
      ref.invalidate(warehousesProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Warehouse saved.')));
      context.pop();
      return;
    } on ApiException catch (e) {
      // For example 409 when another warehouse is already the default.
      if (mounted) setState(() => _error = e);
    } catch (e) {
      debugPrint('Saving a warehouse failed unexpectedly: $e');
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
      title: 'Delete warehouse?',
      message:
          '${widget.initial!.name} will be removed. This cannot be undone.',
      confirmLabel: 'Delete warehouse',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    setState(() => _deleting = true);
    try {
      await ref.read(warehousesRepositoryProvider).delete(widget.initial!.id);
      ref.invalidate(warehousesProvider);
      if (mounted) context.pop();
      return;
    } on ApiException catch (e) {
      // For example 409 when the warehouse holds stock.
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
      appBar: AppBar(title: Text(_isEdit ? 'Edit warehouse' : 'New warehouse')),
      body: ListView(
        padding: const EdgeInsets.all(NtSpace.s4),
        children: [
          Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FieldBlock(
                  label: 'Code',
                  field: TextFormField(
                    controller: _code,
                    textCapitalization: TextCapitalization.characters,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(hintText: 'LL1'),
                    validator: (v) =>
                        (v ?? '').trim().isEmpty ? 'Enter the code.' : null,
                  ),
                ),
                FieldBlock(
                  label: 'Name',
                  field: TextFormField(
                    controller: _name,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      hintText: 'Lilongwe depot',
                    ),
                    validator: (v) =>
                        (v ?? '').trim().isEmpty ? 'Enter the name.' : null,
                  ),
                ),
                FieldBlock(
                  label: 'Address (optional)',
                  field: TextFormField(
                    controller: _address,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.done,
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Default warehouse'),
                  subtitle: const Text(
                    'Only one warehouse can be the default.',
                  ),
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
                  label: _isEdit ? 'Save changes' : 'Create warehouse',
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
                    label: 'Delete warehouse',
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
