/// One change to a stock level. [quantity] is positive for stock in and
/// negative for stock out.
class StockMovement {
  const StockMovement({
    required this.id,
    required this.productId,
    required this.warehouseId,
    required this.movementType,
    required this.quantity,
    required this.unitCost,
    required this.createdAt,
    this.referenceType,
    this.referenceId,
    this.note,
    this.createdBy,
  });

  final String id;
  final String productId;
  final String warehouseId;
  final String movementType;
  final double quantity;
  final double unitCost;
  final String? referenceType;
  final String? referenceId;
  final String? note;
  final String? createdBy;
  final String createdAt;

  factory StockMovement.fromJson(Map<String, dynamic> json) => StockMovement(
    id: json['id'] as String,
    productId: json['product_id'] as String,
    warehouseId: json['warehouse_id'] as String,
    movementType: json['movement_type'] as String? ?? '',
    quantity: (json['quantity'] as num).toDouble(),
    unitCost: (json['unit_cost'] as num?)?.toDouble() ?? 0,
    referenceType: json['reference_type'] as String?,
    referenceId: json['reference_id'] as String?,
    note: json['note'] as String?,
    createdBy: json['created_by'] as String?,
    createdAt: json['created_at'] as String,
  );

  bool get isIn => quantity > 0;

  /// "adjustment_in" becomes "Adjustment in".
  String get typeLabel {
    final text = movementType.replaceAll('_', ' ').trim();
    return text.isEmpty ? 'Movement' : text[0].toUpperCase() + text.substring(1);
  }
}

/// What the Adjust stock form sends. [quantity] is already signed: positive
/// for In, negative for Out. Optional fields are left out when empty.
class StockAdjustmentInput {
  const StockAdjustmentInput({
    required this.productId,
    required this.warehouseId,
    required this.quantity,
    this.unitCost,
    this.note,
  });

  final String productId;
  final String warehouseId;
  final double quantity;
  final double? unitCost;
  final String? note;

  Map<String, dynamic> toJson() => {
    'product_id': productId,
    'warehouse_id': warehouseId,
    'quantity': quantity,
    if (unitCost != null) 'unit_cost': unitCost,
    if (note != null) 'note': note,
  };
}
