/// The signed-in person (API: id, email, full_name, phone?).
class User {
  const User({
    required this.id,
    required this.email,
    required this.fullName,
    this.phone,
  });

  final String id;
  final String email;
  final String fullName;
  final String? phone;

  factory User.fromJson(Map<String, dynamic> json) => User(
    id: json['id'] as String,
    email: json['email'] as String,
    fullName: json['full_name'] as String,
    phone: json['phone'] as String?,
  );
}
