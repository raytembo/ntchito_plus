import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/session/session.dart';
import 'accounts_repository.dart';
import 'ledger_account.dart';

/// The chart of accounts of the current organization. Reloads when the
/// organization changes.
final accountsProvider = FutureProvider<List<LedgerAccount>>((ref) async {
  final organizationId = ref.watch(
    currentOrganizationProvider.select((o) => o?.id),
  );
  if (organizationId == null) return [];
  return ref.watch(accountsRepositoryProvider).all();
});
