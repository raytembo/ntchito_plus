import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_exception.dart';
import '../../core/session/session.dart';
import '../organizations/my_organization.dart';
import '../organizations/organizations_repository.dart';
import 'account.dart';
import 'auth_repository.dart';
import 'user.dart';

/// The signed-in account, or null when signed out.
/// Loading and error only happen while restoring the session at app start.
/// The sign-in and sign-up forms keep their own loading state, so the
/// router never swaps the form away and typed text is never lost.
class AuthController extends AsyncNotifier<Account?> {
  @override
  Future<Account?> build() async {
    final storage = ref.read(sessionStorageProvider);
    final token = await storage.readToken();
    if (token == null) return null;

    ref.read(sessionProvider).token = token;
    try {
      final me = await ref.read(authRepositoryProvider).me();
      return _account(me, await storage.readOrganizationId());
    } on ApiException catch (e) {
      if (e.status == 401) {
        await _clearLocal();
        return null;
      }
      rethrow; // no network: the splash screen shows Retry
    }
  }

  /// Throws ApiException on failure; the form shows the message.
  Future<void> signIn({required String email, required String password}) async {
    final repository = ref.read(authRepositoryProvider);
    final session = ref.read(sessionProvider);
    final storage = ref.read(sessionStorageProvider);

    final result = await repository.login(email: email, password: password);
    session.token = result.token;
    final MeResult me;
    try {
      me = await repository.me();
    } catch (_) {
      session.token = null; // not signed in after all
      rethrow;
    }
    await storage.saveToken(result.token);
    state = AsyncData(_account(me, await storage.readOrganizationId()));
  }

  /// Throws ApiException on failure. Does not sign in.
  Future<void> signUp({
    required String fullName,
    required String email,
    required String password,
  }) => ref
      .read(authRepositoryProvider)
      .signup(email: email, password: password, fullName: fullName);

  /// Makes [organization] the current one and remembers it.
  Future<void> selectOrganization(MyOrganization organization) async {
    final account = accountOf(state);
    if (account == null) return;
    ref.read(sessionProvider).organizationId = organization.id;
    await ref.read(sessionStorageProvider).saveOrganizationId(organization.id);
    state = AsyncData(
      Account(
        user: account.user,
        organizations: account.organizations,
        current: organization,
      ),
    );
  }

  /// Creates an organization, then selects it. Throws ApiException on failure
  /// (for example 409 when the slug is taken); the form shows the message.
  Future<void> createOrganization({
    required String name,
    required String slug,
  }) async {
    final id = await ref
        .read(organizationsRepositoryProvider)
        .create(name: name, slug: slug);
    final me = await ref.read(authRepositoryProvider).me();
    final created = me.organizations.where((o) => o.id == id).firstOrNull;
    final session = ref.read(sessionProvider);
    session.organizationId = created?.id;
    if (created != null) {
      await ref.read(sessionStorageProvider).saveOrganizationId(created.id);
    }
    state = AsyncData(
      Account(user: me.user, organizations: me.organizations, current: created),
    );
  }

  /// Loads /me again, for example after the organization was renamed, and keeps
  /// the current organization selected. Throws ApiException on failure.
  Future<void> reloadAccount() async {
    final account = accountOf(state);
    if (account == null) return;
    final me = await ref.read(authRepositoryProvider).me();
    final current = me.organizations
        .where((o) => o.id == account.current?.id)
        .firstOrNull;
    ref.read(sessionProvider).organizationId = current?.id;
    state = AsyncData(
      Account(user: me.user, organizations: me.organizations, current: current),
    );
  }

  Future<void> signOut() async {
    try {
      await ref.read(authRepositoryProvider).logout();
    } on ApiException {
      // Clear local data anyway, even when the server cannot be reached.
    }
    await _clearLocal();
    state = const AsyncData(null);
  }

  /// Called by ApiClient when any request gets a 401.
  Future<void> expireSession() async {
    await _clearLocal();
    state = const AsyncData(null);
  }

  /// Builds the account and re-selects the remembered organization if the
  /// user still belongs to it.
  Account _account(MeResult me, String? savedOrganizationId) {
    final current = me.organizations
        .where((o) => o.id == savedOrganizationId)
        .firstOrNull;
    ref.read(sessionProvider).organizationId = current?.id;
    return Account(
      user: me.user,
      organizations: me.organizations,
      current: current,
    );
  }

  Future<void> _clearLocal() async {
    final session = ref.read(sessionProvider);
    session.token = null;
    session.organizationId = null;
    await ref.read(sessionStorageProvider).clearAll();
  }
}

final authControllerProvider = AsyncNotifierProvider<AuthController, Account?>(
  AuthController.new,
);

/// The account from an auth state, or null while loading, failed or signed out.
Account? accountOf(AsyncValue<Account?> auth) =>
    auth is AsyncData<Account?> ? auth.value : null;

/// The user from an auth state, or null.
User? userOf(AsyncValue<Account?> auth) => accountOf(auth)?.user;
