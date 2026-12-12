import '../../core/api/api_client.dart';

import 'supplier.dart';

/// The only code that knows the supplier URLs.
class SuppliersRepository {
  SuppliersRepository(this._api);

  final ApiClient _api;

  static const pageSize = 50;

  /// One page of suppliers. [q] searches; [offset] is how many were already loaded.
  Future<List<Supplier>> list({String q = '', int offset = 0}) async {
    final json = await _api.get(
      '/suppliers',
      query: {'q': q, 'limit': '$pageSize', 'offset': '$offset'},
    );
    // An empty list can arrive as null.
    return (json as List? ?? [])
        .map((e) => Supplier.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Supplier> get(String id) async =>
      Supplier.fromJson(await _api.get('/suppliers/$id') as Map<String, dynamic>);

  Future<Supplier> create(SupplierInput input) async => Supplier.fromJson(
    await _api.post('/suppliers', input.toJson()) as Map<String, dynamic>,
  );

  /// PUT replaces the whole supplier.
  Future<Supplier> update(String id, SupplierInput input) async =>
      Supplier.fromJson(
        await _api.put('/suppliers/$id', input.toJson()) as Map<String, dynamic>,
      );

  Future<void> delete(String id) async {
    await _api.delete('/suppliers/$id');
  }
}
