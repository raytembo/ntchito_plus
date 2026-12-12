import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_providers.dart';

/// The only code that knows the organization URLs used so far.
class OrganizationsRepository {
  OrganizationsRepository(this._api);

  final ApiClient _api;

  /// Creates an organization; the user becomes its owner. Returns its id.
  /// Base currency is left out so the server uses MWK.
  Future<String> create({required String name, required String slug}) async {
    final json =
        await _api.post('/organizations', {'name': name, 'slug': slug})
            as Map<String, dynamic>;
    return json['id'] as String;
  }
}

final organizationsRepositoryProvider = Provider<OrganizationsRepository>(
  (ref) => OrganizationsRepository(ref.watch(apiClientProvider)),
);
