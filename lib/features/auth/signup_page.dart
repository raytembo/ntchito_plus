import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_exception.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/secondary_button.dart';
import 'auth_controller.dart';
import 'auth_panel.dart';

/// Create account. Signing up does not sign in, so on success we go back to
/// the sign-in screen with the email filled in.
class SignupPage extends ConsumerStatefulWidget {
  const SignupPage({super.key});

  @override
  ConsumerState<SignupPage> createState() => _SignupPageState();
}

class _SignupPageState extends ConsumerState<SignupPage> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;
  bool _hidePassword = true;
  ApiException? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading || !_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    final email = _email.text.trim();
    try {
      await ref
          .read(authControllerProvider.notifier)
          .signUp(
            fullName: _name.text.trim(),
            email: email,
            password: _password.text,
          );
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e);
      if (mounted) setState(() => _loading = false);
      return;
    } catch (e) {
      debugPrint('Sign-up failed unexpectedly: $e');
      if (mounted) {
        setState(() {
          _error = const ApiException(
            500,
            'The server had a problem. Try again in a moment.',
          );
          _loading = false;
        });
      }
      return;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Account created. Sign in to continue.')),
    );
    context.go('/login', extra: email);
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    return AuthPanel(
      children: [
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AuthField(
                label: 'Full name',
                field: TextFormField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.name],
                  validator: (v) =>
                      (v ?? '').trim().isEmpty ? 'Enter your full name.' : null,
                ),
              ),
              AuthField(
                label: 'Email',
                field: TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.email],
                  validator: (v) {
                    final text = (v ?? '').trim();
                    if (text.isEmpty) return 'Enter your email.';
                    if (!text.contains('@')) {
                      return 'Enter a valid email address.';
                    }
                    return null;
                  },
                ),
              ),
              AuthField(
                label: 'Password',
                field: TextFormField(
                  controller: _password,
                  obscureText: _hidePassword,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.newPassword],
                  onFieldSubmitted: (_) => _submit(),
                  validator: (v) => (v ?? '').length < 8
                      ? 'Use at least 8 characters.'
                      : null,
                  decoration: InputDecoration(
                    hintText: 'At least 8 characters',
                    suffixIcon: IconButton(
                      tooltip: _hidePassword
                          ? 'Show password'
                          : 'Hide password',
                      icon: Icon(
                        _hidePassword ? Icons.visibility : Icons.visibility_off,
                      ),
                      onPressed: () =>
                          setState(() => _hidePassword = !_hidePassword),
                    ),
                  ),
                ),
              ),
              if (error != null)
                AuthErrorBanner(
                  message: error.message,
                  onRetry: error.isNetwork && !_loading ? _submit : null,
                ),
              PrimaryButton(
                label: 'Create account',
                loading: _loading,
                onPressed: _submit,
              ),
            ],
          ),
        ),
        const SizedBox(height: NtSpace.s3),
        SecondaryButton(
          label: 'Back to sign in',
          onPressed: _loading ? null : () => context.go('/login'),
        ),
      ],
    );
  }
}
