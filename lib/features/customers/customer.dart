/// A customer (FLUTTER_PROJECT.md section 4).
class Customer {
  const Customer({
    required this.id,
    required this.name,
    required this.paymentTermsDays,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
    this.code,
    this.email,
    this.phone,
    this.address,
    this.taxNumber,
    this.currency,
    required this.creditLimit,
  });

  final String id;
  final String? code;
  final String name;
  final String? email;
  final String? phone;
  final String? address;
  final String? taxNumber;
  final double creditLimit;
  final int paymentTermsDays;
  final String? currency;
  final bool isActive;
  final String createdAt;
  final String updatedAt;

  factory Customer.fromJson(Map<String, dynamic> json) => Customer(
    id: json['id'] as String,
    code: json['code'] as String?,
    name: json['name'] as String,
    email: json['email'] as String?,
    phone: json['phone'] as String?,
    address: json['address'] as String?,
    taxNumber: json['tax_number'] as String?,
    creditLimit: (json['credit_limit'] as num?)?.toDouble() ?? 0,
    paymentTermsDays: (json['payment_terms_days'] as num?)?.toInt() ?? 0,
    currency: json['currency'] as String?,
    isActive: json['is_active'] as bool? ?? true,
    createdAt: json['created_at'] as String,
    updatedAt: json['updated_at'] as String,
  );

  /// "Due on receipt" or "30 days".
  String get termsLabel =>
      paymentTermsDays == 0 ? 'Due on receipt' : '$paymentTermsDays days';
}

/// What the form sends. PUT replaces the whole object, so every field is always
/// sent. An empty optional field is sent as null, which really clears it.
class CustomerInput {
  const CustomerInput({
    required this.name,
    required this.paymentTermsDays,
    required this.isActive,
    this.code,
    this.email,
    this.phone,
    this.address,
    this.taxNumber,
    this.currency,
    required this.creditLimit,
  });

  final String? code;
  final String name;
  final String? email;
  final String? phone;
  final String? address;
  final String? taxNumber;
  final double creditLimit;
  final int paymentTermsDays;
  final String? currency;
  final bool isActive;

  Map<String, dynamic> toJson() => {
    'code': code,
    'name': name,
    'email': email,
    'phone': phone,
    'address': address,
    'tax_number': taxNumber,
    'credit_limit': creditLimit,
    'payment_terms_days': paymentTermsDays,
    'currency': currency,
    'is_active': isActive,
  };
}
