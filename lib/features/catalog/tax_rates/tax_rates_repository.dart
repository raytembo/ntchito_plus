import '../../../core/api/api_client.dart';
import 'tax_rate.dart';

/// The only code that knows the tax rate URLs. This list has no ?q= search.
class TaxRatesRepository {
  TaxRatesRepository(this._api);

  final ApiClient _api;

  /// Up to 200 tax rates (the API maximum); an organization has only a few.
  Future<List<TaxRate>> list() async {
    final json = await _api.get('/tax-rates', query: {'limit': '200'});
    // An empty list can arrive as null.
    return (json as List? ?? [])
        .map((e) => TaxRate.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<TaxRate> create(TaxRateInput input) async => TaxRate.fromJson(
    await _api.post('/tax-rates', input.toJson()) as Map<String, dynamic>,
  );

  /// PUT replaces the whole tax rate.
  Future<TaxRate> update(String id, TaxRateInput input) async =>
      TaxRate.fromJson(
        await _api.put('/tax-rates/$id', input.toJson()) as Map<String, dynamic>,
      );

  Future<void> delete(String id) async {
    await _api.delete('/tax-rates/$id');
  }
}
