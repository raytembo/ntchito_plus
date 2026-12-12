/// How much of one product is in one warehouse (FLUTTER_PROJECT.md section 4).
/// [avgCost] is calculated by the server; the app only shows it.
class StockLevel {
  const StockLevel({
    required this.productId,
    required this.sku,
    required this.productName,
    required this.warehouseId,
    required this.warehouseCode,
    required this.quantity,
    required this.avgCost,
    required this.updatedAt,
  });

  final String productId;
  final String sku;
  final String productName;
  final String warehouseId;
  final String warehouseCode;
  final double quantity;
  final double avgCost;
  final String updatedAt;

  factory StockLevel.fromJson(Map<String, dynamic> json) => StockLevel(
    productId: json['product_id'] as String,
    sku: json['sku'] as String,
    productName: json['product_name'] as String,
    warehouseId: json['warehouse_id'] as String,
    warehouseCode: json['warehouse_code'] as String,
    quantity: (json['quantity'] as num?)?.toDouble() ?? 0,
    avgCost: (json['avg_cost'] as num?)?.toDouble() ?? 0,
    updatedAt: json['updated_at'] as String? ?? '',
  );
}
