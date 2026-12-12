import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/auth_controller.dart';
import '../../features/organizations/my_organization.dart';
import 'session_storage.dart';

/// What the API client needs on every request. Plain fields, read at call time.
class Session {
  String? token;
  String? organizationId;
}

final sessionProvider = Provider<Session>((ref) => Session());

final sessionStorageProvider = Provider<SessionStorage>(
  (ref) => SessionStorage(),
);

/// owner, admin and staff may write business data.
bool roleCanWrite(String? role) =>
    role == 'owner' || role == 'admin' || role == 'staff';

/// owner and admin may manage members and organization settings.
bool roleCanAdmin(String? role) => role == 'owner' || role == 'admin';

/// The organization the user is working in, or null before they choose one.
final currentOrganizationProvider = Provider<MyOrganization?>(
  (ref) => accountOf(ref.watch(authControllerProvider))?.current,
);

final roleProvider = Provider<String?>(
  (ref) => ref.watch(currentOrganizationProvider)?.role,
);

/// Hide Add, Edit, Delete and Issue buttons when this is false.
/// The server still enforces the rules and answers 403.
final canWriteProvider = Provider<bool>(
  (ref) => roleCanWrite(ref.watch(roleProvider)),
);

/// Show Members and Organization settings only when this is true.
final canAdminProvider = Provider<bool>(
  (ref) => roleCanAdmin(ref.watch(roleProvider)),
);
