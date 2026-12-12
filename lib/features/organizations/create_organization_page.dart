import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_exception.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/field_block.dart';
import '../../core/widgets/inline_error.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/secondary_button.dart';
import '../auth/auth_controller.dart';

/// "Acme Traders Ltd" -> "acme-traders-ltd": lower-case letters, digits, dashes.
String suggestSlug(String name) => name
    .toLowerCase()
    .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
    .replaceAll(RegExp(r'^-+|-+$'), '');

final _slugPattern = RegExp(r'^[a-z0-9]+(-[a-z0-9]+)*$');

/// Create an organization. The user becomes its owner.
class CreateOrganizationPage extends ConsumerStatefulWidget {
  const CreateOrganizationPage({super.key});

  @override
  ConsumerState<CreateOrganizationPage> createState() =>
      _CreateOrganizationPageState();
}

class _CreateOrganizationPageState
    extends ConsumerState<CreateOrganizationPage> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _slug = TextEditingController();
  bool _slugEdited = false;
  bool _loading = false;
  ApiException? _error;

  @override
  void initState() {
    super.initState();
    // Keep suggesting a slug until the user types their own.
    _name.addListener(() {
      if (!_slugEdited) _slug.text = suggestSlug(_name.text);
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _slug.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading || !_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref
          .read(authControllerProvider.notifier)
          .createOrganization(name: _name.text.trim(), slug: _slug.text.trim());
      if (mounted) context.go('/home');
      return;
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e);
    } catch (e) {
      debugPrint('Create organization failed unexpectedly: $e');
      if (mounted) {
        setState(
          () => _error = const ApiException(
            500,
            'The server had a problem. Try again in a moment.',
          ),
        );
      }
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    return Scaffold(
      appBar: AppBar(title: const Text('Create organization')),
      body: ListView(
        padding: const EdgeInsets.all(NtSpace.s4),
        children: [
          Text(
            'Set up your business. You will be its owner.',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: NtSpace.s5),
          Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FieldBlock(
                  label: 'Organization name',
                  field: TextFormField(
                    controller: _name,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    validator: (v) => (v ?? '').trim().isEmpty
                        ? 'Enter the organization name.'
                        : null,
                  ),
                ),
                FieldBlock(
                  label: 'Short name for links',
                  field: TextFormField(
                    controller: _slug,
                    textInputAction: TextInputAction.next,
                    autocorrect: false,
                    onChanged: (_) => _slugEdited = true,
                    decoration: const InputDecoration(
                      helperText: 'Lower-case letters, numbers and dashes',
                    ),
                    validator: (v) {
                      final text = (v ?? '').trim();
                      if (text.isEmpty) return 'Enter a short name.';
                      if (!_slugPattern.hasMatch(text)) {
                        return 'Use lower-case letters, numbers and dashes only.';
                      }
                      return null;
                    },
                  ),
                ),
                FieldBlock(
                  label: 'Currency',
                  field: TextFormField(
                    initialValue: 'MWK',
                    enabled: false,
                    decoration: const InputDecoration(
                      helperText: 'Cannot be changed after you create it',
                    ),
                  ),
                ),
                if (error != null)
                  InlineError(
                    message: error.message,
                    onRetry: error.isNetwork && !_loading ? _submit : null,
                  ),
                PrimaryButton(
                  label: 'Create organization',
                  loading: _loading,
                  onPressed: _submit,
                ),
                // First-time users have nowhere to go back to.
                if (!context.canPop()) ...[
                  const SizedBox(height: NtSpace.s3),
                  SecondaryButton(
                    label: 'Sign out',
                    onPressed: _loading
                        ? null
                        : () => ref
                              .read(authControllerProvider.notifier)
                              .signOut(),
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
