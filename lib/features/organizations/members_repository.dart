import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_providers.dart';
import 'member.dart';

/// The only code that knows the member URLs. Owners and admins only.
class MembersRepository {
  MembersRepository(this._api);

  final ApiClient _api;

  /// Up to 200 members (the API maximum); an organization has only a few.
  Future<List<Member>> list() async {
    final json = await _api.get('/members', query: {'limit': '200'});
    // An empty list can arrive as null.
    return (json as List? ?? [])
        .map((e) => Member.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Adds a person who already has an account. The server answers with a
  /// message when the email is unknown or when only an owner may add an owner.
  Future<void> add({required String email, required String role}) async {
    await _api.post('/members', {'email': email, 'role': role});
  }
}

final membersRepositoryProvider = Provider<MembersRepository>(
  (ref) => MembersRepository(ref.watch(apiClientProvider)),
);
