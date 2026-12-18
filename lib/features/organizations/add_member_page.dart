import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_exception.dart';
import '../../core/session/session.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/colors.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/choice_field.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/field_block.dart';
import '../../core/widgets/inline_error.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/secondary_button.dart';
import '../auth/auth_repository.dart';
import 'member.dart';
import 'members_providers.dart';
import 'members_repository.dart';

final _roleChoices = AsyncValue<List<Choice>>.data([
  for (final entry in memberRoles.entries) Choice(entry.key, entry.value),
]);

enum _Mode { newAccount, existingAccount }

/// Add a person to the organization. Two ways:
/// - New account: the app creates the account (POST /auth/signup, which does
///   not sign anyone in) and then adds it as a member (POST /members).
/// - Existing account: the person already signed up; only the email is needed.
/// Only an owner can add another owner: the server decides and its message is
/// shown on the form.
class AddMemberPage extends ConsumerStatefulWidget {
  const AddMemberPage({super.key});

  @override
  ConsumerState<AddMemberPage> createState() => _AddMemberPageState();
}

class _AddMemberPageState extends ConsumerState<AddMemberPage> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  _Mode _mode = _Mode.newAccount;
  String? _role = 'staff';
  bool _hidePassword = true;
  bool _saving = false;
  ApiException? _error;
  String? _selectionError;

  /// The email whose account was already created by this form. If adding it as
  /// a member failed, the next try skips the sign-up (it would say "taken").
  String? _createdEmail;

  bool get _isNew => _mode == _Mode.newAccount;

  String get _emailKey => _email.text.trim().toLowerCase();

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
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
    final email = _email.text.trim();
    try {
      if (_isNew && _createdEmail != _emailKey) {
        await ref
            .read(authRepositoryProvider)
            .signup(
              email: email,
              password: _password.text,
              fullName: _name.text.trim(),
            );
        _createdEmail = _emailKey;
      }
      await ref.read(membersRepositoryProvider).add(email: email, role: _role!);
      ref.invalidate(membersProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isNew ? 'Account created and member added.' : 'Member added.',
          ),
        ),
      );
      context.pop();
      return;
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = _explain(e));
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

  /// Adds a helpful second sentence to the server's message.
  ApiException _explain(ApiException e) {
    final created = _isNew && _createdEmail == _emailKey;
    if (created && !e.isNetwork) {
      // The account exists now; only the "add" step failed.
      return ApiException(
        e.status,
        '${e.message}. The account was created. Fix this and tap the button again to finish adding them.',
      );
    }
    if (_isNew && e.status == 409) {
      return ApiException(
        e.status,
        '${e.message}. If this person already has an account, choose "Existing account".',
      );
    }
    return e;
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

    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final error = _error;
    return Scaffold(
      appBar: AppBar(title: const Text('Add member')),
      body: ListView(
        padding: const EdgeInsets.all(NtSpace.s4),
        children: [
          SegmentedButton<_Mode>(
            // Selected = ink fill plus a check mark, not orange.
            style: SegmentedButton.styleFrom(
              minimumSize: const Size(0, NtSize.controlHeight),
              selectedBackgroundColor: scheme.onSurface,
              selectedForegroundColor: scheme.surface,
            ),
            segments: const [
              ButtonSegment(value: _Mode.newAccount, label: Text('New account')),
              ButtonSegment(
                value: _Mode.existingAccount,
                label: Text('Existing account'),
              ),
            ],
            selected: {_mode},
            onSelectionChanged: _saving
                ? null
                : (selection) => setState(() {
                    _mode = selection.first;
                    _error = null;
                  }),
          ),
          const SizedBox(height: NtSpace.s3),
          Text(
            _isNew
                ? 'Create a Ntchito Plus account for this person and add them to the organization. '
                      'Give them the password below so they can sign in.'
                : 'The person must already have a Ntchito Plus account.',
            style: text.bodyMedium?.copyWith(color: mutedOf(context)),
          ),
          const SizedBox(height: NtSpace.s5),
          Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_isNew)
                  FieldBlock(
                    label: 'Full name',
                    field: TextFormField(
                      controller: _name,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      validator: (v) =>
                          (v ?? '').trim().isEmpty ? 'Enter their full name.' : null,
                    ),
                  ),
                FieldBlock(
                  label: 'Email',
                  field: TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: _isNew
                        ? TextInputAction.next
                        : TextInputAction.done,
                    autocorrect: false,
                    validator: (v) {
                      final value = (v ?? '').trim();
                      if (value.isEmpty) return 'Enter their email.';
                      if (!value.contains('@')) return 'Enter a valid email address.';
                      return null;
                    },
                  ),
                ),
                if (_isNew)
                  FieldBlock(
                    label: 'Password',
                    field: TextFormField(
                      controller: _password,
                      obscureText: _hidePassword,
                      textInputAction: TextInputAction.done,
                      decoration: InputDecoration(
                        helperText: 'At least 8 characters',
                        suffixIcon: IconButton(
                          tooltip: _hidePassword ? 'Show password' : 'Hide password',
                          icon: Icon(
                            _hidePassword ? Icons.visibility : Icons.visibility_off,
                          ),
                          onPressed: () =>
                              setState(() => _hidePassword = !_hidePassword),
                        ),
                      ),
                      validator: (v) => (v ?? '').length < 8
                          ? 'Use at least 8 characters.'
                          : null,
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
                  label: _isNew ? 'Create account and add' : 'Add member',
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
