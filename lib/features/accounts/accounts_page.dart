import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/async_value_view.dart';
import 'accounts_providers.dart';
import 'ledger_account.dart';

/// The chart of accounts: code, name and type. Read-only.
class AccountsPage extends ConsumerWidget {
  const AccountsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Accounts')),
      body: AsyncValueView<List<LedgerAccount>>(
        value: ref.watch(accountsProvider),
        onRetry: () => ref.invalidate(accountsProvider),
        isEmpty: (accounts) => accounts.isEmpty,
        emptyMessage: 'No accounts yet.',
        data: (accounts) => RefreshIndicator(
          onRefresh: () async {
            await ref.refresh(accountsProvider.future);
          },
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            itemCount: accounts.length,
            separatorBuilder: (context, index) => const Divider(),
            itemBuilder: (context, index) {
              final account = accounts[index];
              return ListTile(
                title: Text('${account.code}  ${account.name}'),
                subtitle: Text(
                  account.isActive
                      ? account.typeLabel
                      : '${account.typeLabel} · Inactive',
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
