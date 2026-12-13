/// Roles a member can have: API value -> label, most powerful first.
const memberRoles = <String, String>{
  'owner': 'Owner',
  'admin': 'Admin',
  'staff': 'Staff',
  'viewer': 'Viewer',
};

String memberRoleLabel(String role) => memberRoles[role] ?? role;

/// A person in the current organization (FLUTTER_PROJECT.md section 4).
class Member {
  const Member({
    required this.userId,
    required this.email,
    required this.fullName,
    required this.role,
    required this.status,
  });

  final String userId;
  final String email;
  final String fullName;
  final String role;
  final String status;

  factory Member.fromJson(Map<String, dynamic> json) => Member(
    userId: json['user_id'] as String,
    email: json['email'] as String? ?? '',
    fullName: json['full_name'] as String? ?? '',
    role: json['role'] as String? ?? '',
    status: json['status'] as String? ?? '',
  );

  /// "active" becomes "Active".
  String get statusLabel =>
      status.isEmpty ? status : status[0].toUpperCase() + status.substring(1);
}
