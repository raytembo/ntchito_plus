import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/session/session.dart';
import 'organization.dart';
import 'organizations_repository.dart';

/// The current organization in full, loaded when Settings opens. Reloads when
/// the user switches organization.
final organizationProvider = FutureProvider.autoDispose<Organization>((ref) {
  ref.watch(currentOrganizationProvider.select((o) => o?.id));
  return ref.watch(organizationsRepositoryProvider).get();
});
