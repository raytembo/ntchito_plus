import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_providers.dart';
import '../organizations/my_organization.dart';
import 'user.dart';

/// What POST /auth/login returns.
class LoginResult {
  const LoginResult({required this.token, required this.user});

  final String token;
  final User user;
}

/// What GET /me returns.
class MeResult {
  const MeResult({required this.user, required this.organizations});

  final User user;
  final List<MyOrganization> organizations;

  factory MeResult.fromJson(Map<String, dynamic> json) => MeResult(
    user: User.fromJson(json['user'] as Map<String, dynamic>),
    organizations: (json['organizations'] as List? ?? [])
        .map((e) => MyOrganization.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}

/// The only code that knows the auth URLs.
class AuthRepository {
  AuthRepository(this._api);

  final ApiClient _api;

  /// Creates the account. It does not sign the user in.
  Future<void> signup({
    required String email,
    required String password,
    required String fullName,
  }) async {
    await _api.post('/auth/signup', {
      'email': email,
      'password': password,
      'full_name': fullName,
    }, handleUnauthorized: false);
  }

  Future<LoginResult> login({
    required String email,
    required String password,
  }) async {
    final json =
        await _api.post('/auth/login', {
              'email': email,
              'password': password,
            }, handleUnauthorized: false)
            as Map<String, dynamic>;
    return LoginResult(
      token: json['token'] as String,
      user: User.fromJson(json['user'] as Map<String, dynamic>),
    );
  }

  Future<void> logout() async {
    await _api.post('/auth/logout', null, handleUnauthorized: false);
  }

  /// The user and their organizations. The controller handles a 401.
  Future<MeResult> me() async {
    final json =
        await _api.get('/me', handleUnauthorized: false) as Map<String, dynamic>;
    return MeResult.fromJson(json);
  }
}

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(ref.watch(apiClientProvider)),
);
