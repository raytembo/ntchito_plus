import '../../../core/api/api_client.dart';
import 'warehouse.dart';

/// The only code that knows the warehouse URLs. This list has no ?q= search.
class WarehousesRepository {
  WarehousesRepository(this._api);

  final ApiClient _api;

  /// Up to 200 warehouses (the API maximum); an organization has only a few.
  Future<List<Warehouse>> list() async {
    final json = await _api.get('/warehouses', query: {'limit': '200'});
    // An empty list can arrive as null.
    return (json as List? ?? [])
        .map((e) => Warehouse.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Warehouse> create(WarehouseInput input) async => Warehouse.fromJson(
    await _api.post('/warehouses', input.toJson()) as Map<String, dynamic>,
  );

  /// PUT replaces the whole warehouse.
  Future<Warehouse> update(String id, WarehouseInput input) async =>
      Warehouse.fromJson(
        await _api.put('/warehouses/$id', input.toJson()) as Map<String, dynamic>,
      );

  Future<void> delete(String id) async {
    await _api.delete('/warehouses/$id');
  }
}
