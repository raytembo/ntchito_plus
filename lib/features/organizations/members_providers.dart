import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/session/session.dart';
import 'member.dart';
import 'members_repository.dart';

/// The members of the current organization. Reloads when the organization
/// changes. Call ref.invalidate(membersProvider) after adding a member.
final membersProvider = FutureProvider<List<Member>>((ref) async {
  final organizationId = ref.watch(
    currentOrganizationProvider.select((o) => o?.id),
  );
  if (organizationId == null) return [];
  return ref.watch(membersRepositoryProvider).list();
});
