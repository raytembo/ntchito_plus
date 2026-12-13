import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ntchito_plus/core/api/api_client.dart';
import 'package:ntchito_plus/core/api/api_exception.dart';
import 'package:ntchito_plus/core/session/session.dart';
import 'package:ntchito_plus/features/organizations/my_organization.dart';
import 'package:ntchito_plus/features/sales/invoices/invoice.dart';
import 'package:ntchito_plus/features/sales/invoices/invoices_repository.dart';
import 'package:ntchito_plus/features/sales/payments/payment.dart';
import 'package:ntchito_plus/features/sales/payments/payment_allocations.dart';
import 'package:ntchito_plus/features/sales/payments/payments_providers.dart';
import 'package:ntchito_plus/features/sales/payments/payments_repository.dart';

Map<String, dynamic> paymentJson(String id, {num amount = 50000, num unallocated = 10000}) => {
  'id': id,
  'customer_id': 'c1',
  'account_id': 'a1',
  'number': 'PAY-2026-00001',
  'method': 'airtel_money',
  'status': 'posted',
  'amount': amount,
  'currency': 'MWK',
  'exchange_rate': 1,
  'paid_at': '2026-12-10T09:00:00Z',
  'reference': 'AM123456',
  'idempotency_key': 'key-1',
  'notes': null,
  'unallocated': unallocated,
  'created_at': '2026-12-10T09:00:01Z',
};

Map<String, dynamic> invoiceJson(String id, {String currency = 'MWK', String status = 'issued'}) => {
  'id': id,
  'customer_id': 'c1',
  'number': 'INV-$id',
  'status': status,
  'currency': currency,
  'balance_due': 40000,
  'total': 40000,
};

PaymentsRepository paymentsFor(Future<http.Response> Function(http.Request) handler) =>
    PaymentsRepository(
      ApiClient(
        baseUrl: 'http://test',
        token: () => 't',
        organizationId: () => 'org-1',
        onUnauthorized: () {},
        client: MockClient(handler),
      ),
    );

http.Response jsonResponse(int status, Object? body) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

PaymentInput inputWith(String key) => PaymentInput(
  customerId: 'c1',
  method: 'airtel_money',
  amount: 50000,
  idempotencyKey: key,
  paidAt: '2026-12-10T09:00:00Z',
  reference: 'AM123456',
  allocations: const [
    AllocationInput(salesInvoiceId: 'i1', amount: 40000),
  ],
);

void main() {
  group('payment models', () {
    test('detail reads allocations that sit beside the payment fields', () {
      final detail = PaymentDetail.fromJson({
        ...paymentJson('p1'),
        'allocations': [
          {'sales_invoice_id': 'i1', 'amount': 40000},
        ],
      });
      expect(detail.payment.unallocated, 10000); // the server's figure
      expect(detail.allocations.single.salesInvoiceId, 'i1');
      expect(detail.allocations.single.amount, 40000);
    });

    test('a payment with no allocations has an empty list', () {
      final detail = PaymentDetail.fromJson(paymentJson('p1', unallocated: 50000));
      expect(detail.allocations, isEmpty);
      expect(detail.payment.unallocated, detail.payment.amount);
    });

    test('method labels and mobile money', () {
      expect(paymentMethodLabel('tnm_mpamba'), 'TNM Mpamba');
      expect(paymentMethodLabel('bank_transfer'), 'Bank transfer');
      expect(isMobileMoney('airtel_money'), isTrue);
      expect(isMobileMoney('tnm_mpamba'), isTrue);
      expect(isMobileMoney('cash'), isFalse);
      expect(isMobileMoney(null), isFalse);
    });
  });

  group('PaymentInput', () {
    test('sends the idempotency key and allocations', () {
      final json = inputWith('key-1').toJson();
      expect(json['idempotency_key'], 'key-1');
      expect(json['paid_at'], '2026-12-10T09:00:00Z');
      expect(json['allocations'], [
        {'sales_invoice_id': 'i1', 'amount': 40000},
      ]);
    });

    test('leaves out empty optional fields and an empty allocation list', () {
      const input = PaymentInput(
        customerId: 'c1',
        method: 'cash',
        amount: 1000,
        idempotencyKey: 'k',
        paidAt: '2026-12-10T09:00:00Z',
      );
      expect(input.toJson().keys.toSet(), {
        'customer_id',
        'method',
        'amount',
        'idempotency_key',
        'paid_at',
      });
    });
  });

  group('PaymentsRepository', () {
    test('create treats 201 and 200 the same way', () async {
      for (final status in [201, 200]) {
        final repo = paymentsFor((r) async => jsonResponse(status, paymentJson('p1')));
        final detail = await repo.create(inputWith('key-1'));
        expect(detail.payment.id, 'p1');
      }
    });

    test('a retry after a dropped connection sends the SAME key', () async {
      final bodies = <Map<String, dynamic>>[];
      var attempt = 0;
      final repo = paymentsFor((r) async {
        bodies.add(jsonDecode(r.body) as Map<String, dynamic>);
        attempt++;
        if (attempt == 1) throw const SocketException('connection lost');
        return jsonResponse(200, paymentJson('p1')); // server already had it
      });

      final input = inputWith('one-key-for-this-form');
      await expectLater(
        repo.create(input),
        throwsA(isA<ApiException>().having((e) => e.status, 'status', 0)),
      );
      final detail = await repo.create(input); // the user taps Retry
      expect(detail.payment.id, 'p1');
      expect(bodies.length, 2);
      expect(bodies[0]['idempotency_key'], bodies[1]['idempotency_key']);
      expect(bodies[1]['idempotency_key'], 'one-key-for-this-form');
    });

    test('over-allocating surfaces the server message', () async {
      final repo = paymentsFor(
        (r) async => jsonResponse(409, {'error': 'allocation exceeds invoice balance'}),
      );
      await expectLater(
        repo.create(inputWith('k')),
        throwsA(
          isA<ApiException>()
              .having((e) => e.status, 'status', 409)
              .having((e) => e.message, 'message', 'allocation exceeds invoice balance'),
        ),
      );
    });

    test('list sends the customer filter, limit and offset', () async {
      late http.Request seen;
      final repo = paymentsFor((r) async {
        seen = r;
        return jsonResponse(200, [paymentJson('p1')]);
      });
      final result = await repo.list(customerId: 'c1', offset: 50);
      expect(seen.url.path, '/sales-payments');
      expect(seen.url.queryParameters, {
        'customer_id': 'c1',
        'limit': '50',
        'offset': '50',
      });
      expect(result.single.number, 'PAY-2026-00001');
    });

    test('list for all customers sends no customer_id and accepts null', () async {
      late http.Request seen;
      final repo = paymentsFor((r) async {
        seen = r;
        return http.Response('null', 200);
      });
      expect(await repo.list(), isEmpty);
      expect(seen.url.queryParameters.containsKey('customer_id'), isFalse);
    });
  });

  group('payable invoices', () {
    test('loads issued and partially paid invoices of one customer', () async {
      final statuses = <String?>[];
      final repo = InvoicesRepository(
        ApiClient(
          baseUrl: 'http://test',
          token: () => 't',
          organizationId: () => 'org-1',
          onUnauthorized: () {},
          client: MockClient((r) async {
            expect(r.url.queryParameters['customer_id'], 'c1');
            expect(r.url.queryParameters['limit'], '200');
            final status = r.url.queryParameters['status'];
            statuses.add(status);
            return jsonResponse(200, [
              invoiceJson('$status-1', status: status!),
            ]);
          }),
        ),
      );
      final invoices = await repo.payableFor('c1');
      expect(statuses.toSet(), {'issued', 'partially_paid'});
      expect(invoices.map((i) => i.id).toSet(), {'issued-1', 'partially_paid-1'});
    });

    test('only invoices in the payment currency are offered', () {
      final all = [
        Invoice.fromJson(invoiceJson('a')),
        Invoice.fromJson(invoiceJson('b', currency: 'USD')),
      ];
      expect(invoicesForPayment(all, 'MWK').map((i) => i.id), ['a']);
      expect(invoicesForPayment(all, 'USD').map((i) => i.id), ['b']);
      expect(invoicesForPayment(all, 'ZAR'), isEmpty);
    });
  });

  group('payments list provider', () {
    test('changing the customer filter restarts the list from the top', () async {
      final repo = _FakePaymentsRepository();
      const org = MyOrganization(
        id: 'org-1',
        name: 'Acme Traders',
        slug: 'acme-traders',
        baseCurrency: 'MWK',
        role: 'owner',
      );
      final container = ProviderContainer(
        overrides: [
          paymentsRepositoryProvider.overrideWithValue(repo),
          currentOrganizationProvider.overrideWithValue(org),
        ],
      );
      addTearDown(container.dispose);

      await container.read(paymentsListProvider.future);
      container.read(paymentCustomerFilterProvider.notifier).set('c1');
      await container.read(paymentsListProvider.future);

      expect(repo.calls, [(customerId: null, offset: 0), (customerId: 'c1', offset: 0)]);
    });
  });
}

class _FakePaymentsRepository extends PaymentsRepository {
  _FakePaymentsRepository()
    : super(
        ApiClient(
          baseUrl: 'http://test',
          token: () => null,
          organizationId: () => null,
          onUnauthorized: () {},
        ),
      );

  final calls = <({String? customerId, int offset})>[];

  @override
  Future<List<SalesPayment>> list({String? customerId, int offset = 0}) async {
    calls.add((customerId: customerId, offset: offset));
    return [SalesPayment.fromJson(paymentJson('p${calls.length}'))];
  }
}
