/// A product or service (FLUTTER_PROJECT.md section 4).
/// Prices are shown with Money.format and never used in calculations.
class Product {
  const Product({
    required this.id,
    required this.sku,
    required this.name,
    required this.unit,
    required this.costPrice,
    required this.salePrice,
    required this.trackStock,
    required this.reorderLevel,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
    this.categoryId,
    this.taxRateId,
    this.barcode,
    this.description,
  });

  final String id;
  final String? categoryId;
  final String? taxRateId;
  final String sku;
  final String? barcode;
  final String name;
  final String? description;
  final String unit;
  final double costPrice;
  final double salePrice;
  final bool trackStock;
  final double reorderLevel;
  final bool isActive;
  final String createdAt;
  final String updatedAt;

  factory Product.fromJson(Map<String, dynamic> json) => Product(
    id: json['id'] as String,
    categoryId: json['category_id'] as String?,
    taxRateId: json['tax_rate_id'] as String?,
    sku: json['sku'] as String,
    barcode: json['barcode'] as String?,
    name: json['name'] as String,
    description: json['description'] as String?,
    unit: json['unit'] as String? ?? 'each',
    costPrice: (json['cost_price'] as num?)?.toDouble() ?? 0,
    salePrice: (json['sale_price'] as num?)?.toDouble() ?? 0,
    trackStock: json['track_stock'] as bool? ?? true,
    reorderLevel: (json['reorder_level'] as num?)?.toDouble() ?? 0,
    isActive: json['is_active'] as bool? ?? true,
    createdAt: json['created_at'] as String,
    updatedAt: json['updated_at'] as String,
  );
}

/// What the form sends. PUT replaces the whole product, so every field is sent.
/// Empty optional fields are sent as null, which really clears them.
class ProductInput {
  const ProductInput({
    required this.sku,
    required this.name,
    required this.unit,
    required this.costPrice,
    required this.salePrice,
    required this.trackStock,
    required this.reorderLevel,
    required this.isActive,
    this.categoryId,
    this.taxRateId,
    this.barcode,
    this.description,
  });

  final String? categoryId;
  final String? taxRateId;
  final String sku;
  final String? barcode;
  final String name;
  final String? description;
  final String unit;
  final double costPrice;
  final double salePrice;
  final bool trackStock;
  final double reorderLevel;
  final bool isActive;

  Map<String, dynamic> toJson() => {
    'category_id': categoryId,
    'tax_rate_id': taxRateId,
    'sku': sku,
    'barcode': barcode,
    'name': name,
    'description': description,
    'unit': unit,
    'cost_price': costPrice,
    'sale_price': salePrice,
    'track_stock': trackStock,
    'reorder_level': reorderLevel,
    'is_active': isActive,
  };
}
