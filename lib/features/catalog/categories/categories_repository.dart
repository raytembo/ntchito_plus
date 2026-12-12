import '../../../core/api/api_client.dart';
import 'category.dart';

/// The only code that knows the category URLs. This list has no ?q= search.
class CategoriesRepository {
  CategoriesRepository(this._api);

  final ApiClient _api;

  /// Up to 200 categories (the API maximum).
  Future<List<Category>> list() async {
    final json = await _api.get('/categories', query: {'limit': '200'});
    // An empty list can arrive as null.
    return (json as List? ?? [])
        .map((e) => Category.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Category> create(CategoryInput input) async => Category.fromJson(
    await _api.post('/categories', input.toJson()) as Map<String, dynamic>,
  );

  /// PUT replaces the whole category.
  Future<Category> update(String id, CategoryInput input) async =>
      Category.fromJson(
        await _api.put('/categories/$id', input.toJson()) as Map<String, dynamic>,
      );

  Future<void> delete(String id) async {
    await _api.delete('/categories/$id');
  }
}
