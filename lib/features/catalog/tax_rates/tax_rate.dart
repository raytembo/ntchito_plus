/// A tax rate (FLUTTER_PROJECT.md section 4). [rate] is a percent, e.g. 16.5.
class TaxRate {
  const TaxRate({
    required this.id,
    required this.name,
    required this.rate,
    required this.isDefault,
    required this.isActive,
  });

  final String id;
  final String name;
  final double rate;
  final bool isDefault;
  final bool isActive;

  factory TaxRate.fromJson(Map<String, dynamic> json) => TaxRate(
    id: json['id'] as String,
    name: json['name'] as String,
    rate: (json['rate'] as num).toDouble(),
    isDefault: json['is_default'] as bool? ?? false,
    isActive: json['is_active'] as bool? ?? true,
  );
}

/// What the form sends. PUT replaces the whole tax rate, so all fields go.
class TaxRateInput {
  const TaxRateInput({
    required this.name,
    required this.rate,
    required this.isDefault,
    required this.isActive,
  });

  final String name;
  final double rate;
  final bool isDefault;
  final bool isActive;

  Map<String, dynamic> toJson() => {
    'name': name,
    'rate': rate,
    'is_default': isDefault,
    'is_active': isActive,
  };
}
