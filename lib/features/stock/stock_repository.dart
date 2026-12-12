import '../../core/api/api_client.dart';
import 'stock_level.dart';
import 'stock_movement.dart';

/// The only code that knows the stock URLs.
class StockRepository {
  StockRepository(this._api);

  final ApiClient _api;

  static const pageSize = 50;

  /// One page of stock levels. [warehouseId] filters; [offset] is how many
  /// were already loaded.
  Future<List<StockLevel>> levels({String? warehouseId, int offset = 0}) async {
    final json = await _api.get(
      '/stock-levels',
      query: {
        'warehouse_id': warehouseId ?? '',
        'limit': '$pageSize',
        'offset': '$offset',
      },
    );
    // An empty list can arrive as null.
    return (json as List? ?? [])
        .map((e) => StockLevel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// One page of movements for one product in one warehouse, in the order the
  /// server sends them (newest first).
  Future<List<StockMovement>> movements({
    required String productId,
    required String warehouseId,
    int offset = 0,
  }) async {
    final json = await _api.get(
      '/stock-movements',
      query: {
        'product_id': productId,
        'warehouse_id': warehouseId,
        'limit': '$pageSize',
        'offset': '$offset',
      },
    );
    return (json as List? ?? [])
        .map((e) => StockMovement.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Adds or removes stock. Throws ApiException; 409 means not enough stock.
  Future<void> adjust(StockAdjustmentInput input) async {
    await _api.post('/stock-adjustments', input.toJson());
  }
}
