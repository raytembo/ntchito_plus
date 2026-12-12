import 'package:flutter/foundation.dart' hide Category;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/choice_field.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/delete_button.dart';
import '../../../core/widgets/field_block.dart';
import '../../../core/widgets/inline_error.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/secondary_button.dart';
import 'categories_providers.dart';
import 'category.dart';

/// Create a category, or edit [initial] (the row the user tapped in the list).
class CategoryFormPage extends ConsumerStatefulWidget {
  const CategoryFormPage({super.key, this.initial});

  final Category? initial;

  @override
  ConsumerState<CategoryFormPage> createState() => _CategoryFormPageState();
}

class _CategoryFormPageState extends ConsumerState<CategoryFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.initial?.name);
  late String? _parentId = widget.initial?.parentId;
  bool _saving = false;
  bool _deleting = false;
  ApiException? _error;

  bool get _isEdit => widget.initial != null;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final input = CategoryInput(name: _name.text.trim(), parentId: _parentId);
    try {
      final repository = ref.read(categoriesRepositoryProvider);
      if (_isEdit) {
        await repository.update(widget.initial!.id, input);
      } else {
        await repository.create(input);
      }
      ref.invalidate(categoriesProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Category saved.')));
      context.pop();
      return;
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e);
    } catch (e) {
      debugPrint('Saving a category failed unexpectedly: $e');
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
      title: 'Delete category?',
      message:
          '${widget.initial!.name} will be removed. This cannot be undone.',
      confirmLabel: 'Delete category',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    setState(() => _deleting = true);
    try {
      await ref.read(categoriesRepositoryProvider).delete(widget.initial!.id);
      ref.invalidate(categoriesProvider);
      if (mounted) context.pop();
      return;
    } on ApiException catch (e) {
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
    // A category cannot be its own parent.
    final parents = ref
        .watch(categoriesProvider)
        .whenData(
          (list) => [
            for (final c in list)
              if (c.id != widget.initial?.id) Choice(c.id, c.name),
          ],
        );

    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit category' : 'New category')),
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
                    textInputAction: TextInputAction.done,
                    validator: (v) =>
                        (v ?? '').trim().isEmpty ? 'Enter the name.' : null,
                  ),
                ),
                FieldBlock(
                  label: 'Inside category (optional)',
                  field: ChoiceField(
                    choices: parents,
                    value: _parentId,
                    noneLabel: 'No parent',
                    onChanged: (value) => setState(() => _parentId = value),
                    onRetry: () => ref.invalidate(categoriesProvider),
                  ),
                ),
                if (error != null)
                  InlineError(
                    message: error.message,
                    onRetry: error.isNetwork && !_saving ? _submit : null,
                  ),
                PrimaryButton(
                  label: _isEdit ? 'Save changes' : 'Create category',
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
                    label: 'Delete category',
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
