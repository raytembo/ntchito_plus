import '../../../core/api/api_client.dart';
import 'invoice.dart';

/// The only code that knows the sales invoice URLs. There is no edit call:
/// a draft is changed by deleting it and creating a new one.
class InvoicesRepository {
  InvoicesRepository(this._api);

  final ApiClient _api;

  static const pageSize = 50;

  /// One page of invoices. [status] filters (null means all).
  Future<List<Invoice>> list({String? status, int offset = 0}) async {
    final json = await _api.get(
      '/sales-invoices',
      query: {
        'status': status ?? '',
        'limit': '$pageSize',
        'offset': '$offset',
      },
    );
    // An empty list can arrive as null.
    return (json as List? ?? [])
        .map((e) => Invoice.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<InvoiceDetail> get(String id) async => InvoiceDetail.fromJson(
    await _api.get('/sales-invoices/$id') as Map<String, dynamic>,
  );

  /// Creates a draft and returns its id.
  Future<String> create(InvoiceInput input) async {
    final json =
        await _api.post('/sales-invoices', input.toJson())
            as Map<String, dynamic>;
    return json['id'] as String;
  }

  /// Drafts only.
  Future<void> delete(String id) async {
    await _api.delete('/sales-invoices/$id');
  }

  /// Gives the draft its number. The detail is loaded again afterwards.
  Future<void> issue(String id) async {
    await _api.post('/sales-invoices/$id/issue', null);
  }

  /// The server refuses (409) when the invoice has payments.
  Future<void> voidInvoice(String id) async {
    await _api.post('/sales-invoices/$id/void', null);
  }
}
