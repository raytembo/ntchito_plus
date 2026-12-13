import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_exception.dart';
import '../../core/form_utils.dart';
import '../../core/session/session.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/async_value_view.dart';
import '../../core/widgets/choice_field.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/field_block.dart';
import '../../core/widgets/inline_error.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/secondary_button.dart';
import '../auth/auth_controller.dart';
import 'organization.dart';
import 'organization_providers.dart';
import 'organizations_repository.dart';

const _months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

final _monthChoices = AsyncValue<List<Choice>>.data([
  for (var i = 0; i < _months.length; i++) Choice('${i + 1}', _months[i]),
]);

/// Edit the organization. Owners and admins only. The slug and the base
/// currency are shown but cannot be changed.
class OrganizationSettingsPage extends ConsumerWidget {
  const OrganizationSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Organization')),
      body: !ref.watch(canAdminProvider)
          ? const EmptyState(
              message: 'Only owners and admins can change organization settings.',
            )
          : AsyncValueView<Organization>(
              value: ref.watch(organizationProvider),
              onRetry: () => ref.invalidate(organizationProvider),
              data: (organization) => _SettingsForm(organization: organization),
            ),
    );
  }
}

class _SettingsForm extends ConsumerStatefulWidget {
  const _SettingsForm({required this.organization});

  final Organization organization;

  @override
  ConsumerState<_SettingsForm> createState() => _SettingsFormState();
}

class _SettingsFormState extends ConsumerState<_SettingsForm> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.organization.name);
  late final _taxNumber = TextEditingController(text: widget.organization.taxNumber);
  late final _phone = TextEditingController(text: widget.organization.phone);
  late final _email = TextEditingController(text: widget.organization.email);
  late final _address = TextEditingController(text: widget.organization.address);
  late final _country = TextEditingController(text: widget.organization.country);
  late String? _month = '${widget.organization.fiscalYearStartMonth}';
  late bool _allowNegativeStock = widget.organization.allowNegativeStock;
  bool _saving = false;
  ApiException? _error;
  String? _selectionError;

  @override
  void dispose() {
    for (final controller in [_name, _taxNumber, _phone, _email, _address, _country]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    final valid = _formKey.currentState!.validate();
    setState(
      () => _selectionError = _month == null ? 'Choose the first month of the fiscal year.' : null,
    );
    if (_saving || !valid || _month == null) return;

    setState(() {
      _saving = true;
      _error = null;
    });
    // Every field is sent, so nothing the user did not touch is lost.
    final input = OrganizationInput(
      name: _name.text.trim(),
      country: _country.text.trim(),
      taxNumber: emptyToNull(_taxNumber.text),
      phone: emptyToNull(_phone.text),
      email: emptyToNull(_email.text),
      address: emptyToNull(_address.text),
      fiscalYearStartMonth: int.parse(_month!),
      allowNegativeStock: _allowNegativeStock,
    );
    try {
      await ref.read(organizationsRepositoryProvider).update(input);
      // The saved name must also show in More and on Home.
      try {
        await ref.read(authControllerProvider.notifier).reloadAccount();
      } on ApiException catch (e) {
        debugPrint('Saved, but could not reload the organization list: $e');
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Organization saved.')),
      );
      context.pop();
      return;
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e);
    } catch (e) {
      debugPrint('Saving the organization failed unexpectedly: $e');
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
    final organization = widget.organization;
    final error = _error;
    return ListView(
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
                      (v ?? '').trim().isEmpty ? 'Enter the organization name.' : null,
                ),
              ),
              FieldBlock(
                label: 'Short name for links',
                field: TextFormField(
                  initialValue: organization.slug,
                  enabled: false,
                  decoration: const InputDecoration(
                    helperText: 'Cannot be changed',
                  ),
                ),
              ),
              FieldBlock(
                label: 'Currency',
                field: TextFormField(
                  initialValue: organization.baseCurrency,
                  enabled: false,
                  decoration: const InputDecoration(
                    helperText: 'Cannot be changed',
                  ),
                ),
              ),
              FieldBlock(
                label: 'Country',
                field: TextFormField(
                  controller: _country,
                  textInputAction: TextInputAction.next,
                  validator: (v) =>
                      (v ?? '').trim().isEmpty ? 'Enter the country.' : null,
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
                label: 'Fiscal year starts in',
                field: ChoiceField(
                  choices: _monthChoices,
                  value: _month,
                  noneLabel: 'Choose a month',
                  onChanged: (value) => setState(() => _month = value),
                  onRetry: () {},
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Allow negative stock'),
                subtitle: const Text(
                  'Let stock go below zero when you sell or remove more than you have.',
                ),
                value: _allowNegativeStock,
                onChanged: (value) => setState(() => _allowNegativeStock = value),
              ),
              const SizedBox(height: NtSpace.s4),
              if (_selectionError != null) InlineError(message: _selectionError!),
              if (error != null)
                InlineError(
                  message: error.message,
                  onRetry: error.isNetwork && !_saving ? _submit : null,
                ),
              PrimaryButton(
                label: 'Save changes',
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
    );
  }
}
