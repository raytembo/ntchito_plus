import '../../../core/api/api_client.dart';
import 'payment.dart';

/// The only code that knows the payment URLs. There is no edit, void or
/// delete: a recorded payment is final in this version.
class PaymentsRepository {
  PaymentsRepository(this._api);

  final ApiClient _api;

  static const pageSize = 50;

  /// One page of payments. [customerId] filters.
  Future<List<SalesPayment>> list({String? customerId, int offset = 0}) async {
    final json = await _api.get(
      '/sales-payments',
      query: {
        'customer_id': customerId ?? '',
        'limit': '$pageSize',
        'offset': '$offset',
      },
    );
    // An empty list can arrive as null.
    return (json as List? ?? [])
        .map((e) => SalesPayment.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<PaymentDetail> get(String id) async => PaymentDetail.fromJson(
    await _api.get('/sales-payments/$id') as Map<String, dynamic>,
  );

  /// Records a payment. Status 201 (new) and 200 (the same idempotency key was
  /// already used, so the original payment comes back) are both success: the
  /// ApiClient treats every 2xx the same way.
  Future<PaymentDetail> create(PaymentInput input) async =>
      PaymentDetail.fromJson(
        await _api.post('/sales-payments', input.toJson())
            as Map<String, dynamic>,
      );
}
