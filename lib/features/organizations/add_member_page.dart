import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_exception.dart';
import '../../core/session/session.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/choice_field.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/field_block.dart';
import '../../core/widgets/inline_error.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/secondary_button.dart';
import 'member.dart';
import 'members_providers.dart';
import 'members_repository.dart';

final _roleChoices = AsyncValue<List<Choice>>.data([
  for (final entry in memberRoles.entries) Choice(entry.key, entry.value),
]);

/// Add a person to the organization by email. They must already have an
/// account. Only an owner can add another owner: the server decides and its
/// message is shown on the form.
class AddMemberPage extends ConsumerStatefulWidget {
  const AddMemberPage({super.key});

  @override
  ConsumerState<AddMemberPage> createState() => _AddMemberPageState();
}

class _AddMemberPageState extends ConsumerState<AddMemberPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  String? _role = 'staff';
  bool _saving = false;
  ApiException? _error;
  String? _selectionError;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final valid = _formKey.currentState!.validate();
    setState(() => _selectionError = _role == null ? 'Choose a role.' : null);
    if (_saving || !valid || _role == null) return;

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(membersRepositoryProvider)
          .add(email: _email.text.trim(), role: _role!);
      ref.invalidate(membersProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Member added.')),
      );
      context.pop();
      return;
    } on ApiException catch (e) {
      // For example "no account with this email" or "only an owner can add an owner".
      if (mounted) setState(() => _error = e);
    } catch (e) {
      debugPrint('Adding a member failed unexpectedly: $e');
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
    if (!ref.watch(canAdminProvider)) {
      return Scaffold(
        appBar: AppBar(title: const Text('Add member')),
        body: const EmptyState(
          message: 'Only owners and admins can manage members.',
        ),
      );
    }

    final error = _error;
    return Scaffold(
      appBar: AppBar(title: const Text('Add member')),
      body: ListView(
        padding: const EdgeInsets.all(NtSpace.s4),
        children: [
          Text(
            'The person must already have a Ntchito Plus account.',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: NtSpace.s5),
          Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FieldBlock(
                  label: 'Email',
                  field: TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.done,
                    autocorrect: false,
                    validator: (v) {
                      final text = (v ?? '').trim();
                      if (text.isEmpty) return 'Enter their email.';
                      if (!text.contains('@')) return 'Enter a valid email address.';
                      return null;
                    },
                  ),
                ),
                FieldBlock(
                  label: 'Role',
                  field: ChoiceField(
                    choices: _roleChoices,
                    value: _role,
                    noneLabel: 'Choose a role',
                    onChanged: (value) => setState(() => _role = value),
                    onRetry: () {},
                  ),
                ),
                if (_selectionError != null) InlineError(message: _selectionError!),
                if (error != null)
                  InlineError(
                    message: error.message,
                    onRetry: error.isNetwork && !_saving ? _submit : null,
                  ),
                PrimaryButton(
                  label: 'Add member',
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
