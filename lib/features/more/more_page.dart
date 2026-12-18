import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/session/session.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../core/widgets/nav_row.dart';
import '../auth/auth_controller.dart';
import '../../core/theme/colors.dart';

/// Current organization and role, the catalog (Products, Categories, Tax rates,
/// Warehouses), Accounts, Members and Organization (owners and admins), Switch
/// organization, Profile and Sign out.
class MorePage extends ConsumerStatefulWidget {
  const MorePage({super.key});

  @override
  ConsumerState<MorePage> createState() => _MorePageState();
}

class _MorePageState extends ConsumerState<MorePage> {
  bool _signingOut = false;

  Future<void> _signOut() async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Sign out?',
      message: 'You will need to sign in again to use Ntchito Plus.',
      confirmLabel: 'Sign out',
    );
    if (!confirmed || !mounted) return;
    setState(() => _signingOut = true);
    await ref.read(authControllerProvider.notifier).signOut();
    // The router moves to the sign-in screen, which replaces this page.
    if (mounted) setState(() => _signingOut = false);
  }

  @override
  Widget build(BuildContext context) {
    final organization = ref.watch(currentOrganizationProvider);
    final canAdmin = ref.watch(canAdminProvider);
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('More')),
      body: ListView(
        padding: const EdgeInsets.all(NtSpace.s4),
        children: [
          if (organization != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(NtSpace.s5),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Organization',
                      style: text.bodyMedium?.copyWith(color: mutedOf(context)),
                    ),
                    const SizedBox(height: NtSpace.s1),
                    Text(organization.name, style: text.titleLarge),
                    const SizedBox(height: NtSpace.s3),
                    Text('Your role: ${organization.roleLabel}'),
                    Text('Currency: ${organization.baseCurrency}'),
                  ],
                ),
              ),
            ),
          const SizedBox(height: NtSpace.s4),
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                NavRow(
                  icon: Icons.shopping_bag_outlined,
                  label: 'Products',
                  onTap: _signingOut ? null : () => context.push('/more/products'),
                ),
                const Divider(),
                NavRow(
                  icon: Icons.folder_outlined,
                  label: 'Categories',
                  onTap: _signingOut
                      ? null
                      : () => context.push('/more/categories'),
                ),
                const Divider(),
                NavRow(
                  icon: Icons.percent,
                  label: 'Tax rates',
                  onTap: _signingOut
                      ? null
                      : () => context.push('/more/tax-rates'),
                ),
                const Divider(),
                NavRow(
                  icon: Icons.store_outlined,
                  label: 'Warehouses',
                  onTap: _signingOut
                      ? null
                      : () => context.push('/more/warehouses'),
                ),
                const Divider(),
                NavRow(
                  icon: Icons.account_balance_outlined,
                  label: 'Accounts',
                  onTap: _signingOut ? null : () => context.push('/more/accounts'),
                ),
                const Divider(),
                // Members and Organization are for owners and admins only.
                if (canAdmin) ...[
                  NavRow(
                    icon: Icons.group_outlined,
                    label: 'Members',
                    onTap: _signingOut ? null : () => context.push('/more/members'),
                  ),
                  const Divider(),
                  NavRow(
                    icon: Icons.business_outlined,
                    label: 'Organization',
                    onTap: _signingOut
                        ? null
                        : () => context.push('/more/organization'),
                  ),
                  const Divider(),
                ],
                NavRow(
                  icon: Icons.swap_horiz,
                  label: 'Switch organization',
                  onTap: _signingOut
                      ? null
                      : () => context.push('/organizations'),
                ),
                const Divider(),
                NavRow(
                  icon: Icons.person_outline,
                  label: 'Profile',
                  onTap: _signingOut ? null : () => context.go('/more/profile'),
                ),
                const Divider(),
                NavRow(
                  icon: Icons.logout,
                  label: 'Sign out',
                  onTap: _signingOut ? null : _signOut,
                  trailing: _signingOut
                      ? const SizedBox(
                          width: NtSpace.s5,
                          height: NtSpace.s5,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : null,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
