/// An organization the signed-in user belongs to (one item of GET /me).
class MyOrganization {
  const MyOrganization({
    required this.id,
    required this.name,
    required this.slug,
    required this.baseCurrency,
    required this.role,
  });

  final String id;
  final String name;
  final String slug;
  final String baseCurrency;

  /// owner, admin, staff or viewer.
  final String role;

  factory MyOrganization.fromJson(Map<String, dynamic> json) => MyOrganization(
    id: json['id'] as String,
    name: json['name'] as String,
    slug: json['slug'] as String,
    baseCurrency: json['base_currency'] as String,
    role: json['role'] as String,
  );

  /// "Owner", "Admin", "Staff", "Viewer".
  String get roleLabel =>
      role.isEmpty ? role : role[0].toUpperCase() + role.substring(1);
}
