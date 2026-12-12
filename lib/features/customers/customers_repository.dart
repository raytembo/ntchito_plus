import '../../core/api/api_client.dart';

import 'customer.dart';

/// The only code that knows the customer URLs.
class CustomersRepository {
  CustomersRepository(this._api);

  final ApiClient _api;

  static const pageSize = 50;

  /// One page of customers. [q] searches; [offset] is how many were already loaded.
  Future<List<Customer>> list({String q = '', int offset = 0}) async {
    final json = await _api.get(
      '/customers',
      query: {'q': q, 'limit': '$pageSize', 'offset': '$offset'},
    );
    // An empty list can arrive as null.
    return (json as List? ?? [])
        .map((e) => Customer.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Every customer, loaded in pages of 200 (the API maximum). Used to show
  /// customer names on invoices and in the invoice customer picker.
  Future<List<Customer>> all() async {
    const batch = 200;
    final customers = <Customer>[];
    while (true) {
      final json = await _api.get(
        '/customers',
        query: {'limit': '$batch', 'offset': '${customers.length}'},
      );
      final page = (json as List? ?? [])
          .map((e) => Customer.fromJson(e as Map<String, dynamic>))
          .toList();
      customers.addAll(page);
      if (page.length < batch) return customers;
    }
  }

  Future<Customer> get(String id) async =>
      Customer.fromJson(await _api.get('/customers/$id') as Map<String, dynamic>);

  Future<Customer> create(CustomerInput input) async => Customer.fromJson(
    await _api.post('/customers', input.toJson()) as Map<String, dynamic>,
  );

  /// PUT replaces the whole customer.
  Future<Customer> update(String id, CustomerInput input) async =>
      Customer.fromJson(
        await _api.put('/customers/$id', input.toJson()) as Map<String, dynamic>,
      );

  Future<void> delete(String id) async {
    await _api.delete('/customers/$id');
  }
}
