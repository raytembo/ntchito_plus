/// The current organization in full (FLUTTER_PROJECT.md section 4). `/me` only
/// lists a short form of it (MyOrganization); this is what Settings edits.
class Organization {
  const Organization({
    required this.id,
    required this.name,
    required this.slug,
    required this.country,
    required this.baseCurrency,
    required this.fiscalYearStartMonth,
    required this.allowNegativeStock,
    required this.status,
    required this.createdAt,
    this.taxNumber,
    this.phone,
    this.email,
    this.address,
  });

  final String id;
  final String name;
  final String slug;
  final String country;
  final String baseCurrency;
  final String? taxNumber;
  final String? phone;
  final String? email;
  final String? address;

  /// 1 (January) to 12 (December).
  final int fiscalYearStartMonth;
  final bool allowNegativeStock;
  final String status;
  final String createdAt;

  factory Organization.fromJson(Map<String, dynamic> json) => Organization(
    id: json['id'] as String,
    name: json['name'] as String,
    slug: json['slug'] as String? ?? '',
    country: json['country'] as String? ?? '',
    baseCurrency: json['base_currency'] as String? ?? '',
    taxNumber: json['tax_number'] as String?,
    phone: json['phone'] as String?,
    email: json['email'] as String?,
    address: json['address'] as String?,
    fiscalYearStartMonth: (json['fiscal_year_start_month'] as num?)?.toInt() ?? 1,
    allowNegativeStock: json['allow_negative_stock'] as bool? ?? false,
    status: json['status'] as String? ?? '',
    createdAt: json['created_at'] as String? ?? '',
  );
}

/// What Settings sends. PUT replaces the whole organization, so every editable
/// field is always sent (a cleared optional box goes as null). The slug and the
/// base currency cannot be changed, so they are never sent.
class OrganizationInput {
  const OrganizationInput({
    required this.name,
    required this.country,
    required this.fiscalYearStartMonth,
    required this.allowNegativeStock,
    this.taxNumber,
    this.phone,
    this.email,
    this.address,
  });

  final String name;
  final String country;
  final String? taxNumber;
  final String? phone;
  final String? email;
  final String? address;
  final int fiscalYearStartMonth;
  final bool allowNegativeStock;

  Map<String, dynamic> toJson() => {
    'name': name,
    'country': country,
    'tax_number': taxNumber,
    'phone': phone,
    'email': email,
    'address': address,
    'fiscal_year_start_month': fiscalYearStartMonth,
    'allow_negative_stock': allowNegativeStock,
  };
}
