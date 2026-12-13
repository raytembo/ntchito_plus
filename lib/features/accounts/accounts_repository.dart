import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_providers.dart';
import 'ledger_account.dart';

/// The only code that knows the chart of accounts URL. Read-only.
class AccountsRepository {
  AccountsRepository(this._api);

  final ApiClient _api;

  /// Every account, loaded in pages of 200 (the API maximum).
  Future<List<LedgerAccount>> all() async {
    const batch = 200;
    final accounts = <LedgerAccount>[];
    while (true) {
      final json = await _api.get(
        '/accounts',
        query: {'limit': '$batch', 'offset': '${accounts.length}'},
      );
      final page = (json as List? ?? [])
          .map((e) => LedgerAccount.fromJson(e as Map<String, dynamic>))
          .toList();
      accounts.addAll(page);
      if (page.length < batch) return accounts;
    }
  }
}

final accountsRepositoryProvider = Provider<AccountsRepository>(
  (ref) => AccountsRepository(ref.watch(apiClientProvider)),
);
