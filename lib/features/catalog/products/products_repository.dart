import '../../../core/api/api_client.dart';
import 'product.dart';

/// The only code that knows the product URLs.
class ProductsRepository {
  ProductsRepository(this._api);

  final ApiClient _api;

  static const pageSize = 50;

  /// One page of products. [q] matches name or SKU; [categoryId] filters;
  /// [offset] is how many were already loaded.
  Future<List<Product>> list({
    String q = '',
    String? categoryId,
    int offset = 0,
  }) async {
    final json = await _api.get(
      '/products',
      query: {
        'q': q,
        'category_id': categoryId ?? '',
        'limit': '$pageSize',
        'offset': '$offset',
      },
    );
    // An empty list can arrive as null.
    return (json as List? ?? [])
        .map((e) => Product.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Every product, loaded in pages of 200 (the API maximum). Used for lookups
  /// such as reorder levels and the Adjust stock product picker.
  Future<List<Product>> all() async {
    const batch = 200;
    final products = <Product>[];
    while (true) {
      final json = await _api.get(
        '/products',
        query: {'limit': '$batch', 'offset': '${products.length}'},
      );
      final page = (json as List? ?? [])
          .map((e) => Product.fromJson(e as Map<String, dynamic>))
          .toList();
      products.addAll(page);
      if (page.length < batch) return products;
    }
  }

  Future<Product> get(String id) async {
    final json = await _api.get('/products/$id');
    return Product.fromJson(json as Map<String, dynamic>);
  }

  Future<Product> create(ProductInput input) async => Product.fromJson(
    await _api.post('/products', input.toJson()) as Map<String, dynamic>,
  );

  /// PUT replaces the whole product.
  Future<Product> update(String id, ProductInput input) async =>
      Product.fromJson(
        await _api.put('/products/$id', input.toJson()) as Map<String, dynamic>,
      );

  Future<void> delete(String id) async {
    await _api.delete('/products/$id');
  }
}
