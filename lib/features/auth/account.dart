import '../organizations/my_organization.dart';
import 'user.dart';

/// Everything known after signing in: who, which organizations they belong to,
/// and which one is chosen right now (null until they pick).
class Account {
  const Account({
    required this.user,
    required this.organizations,
    required this.current,
  });

  final User user;
  final List<MyOrganization> organizations;
  final MyOrganization? current;
}
