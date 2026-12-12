import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
// Change "ntchito_plus_app" if your Flutter package has a different name.
import 'package:ntchito_plus/core/api/api_client.dart';
import 'package:ntchito_plus/core/session/session.dart';
import 'package:ntchito_plus/features/customers/customer.dart';
import 'package:ntchito_plus/features/customers/customers_providers.dart';
import 'package:ntchito_plus/features/organizations/my_organization.dart';
import 'package:ntchito_plus/features/sales/invoices/invoice.dart';
import 'package:ntchito_plus/features/sales/invoices/invoices_providers.dart';
import 'package:ntchito_plus/features/sales/invoices/invoices_repository.dart';

Map<String, dynamic> invoiceJson(
  String id, {
  String status = 'draft',
  String? number,
}) => {
  'id': id,
  'customer_id': 'c1',
  'number': number,
  'status': status,
  'issue_date': '2026-12-10',
  'due_date': '2026-12-31',
  'currency': 'MWK',
  'exchange_rate': 1,
  'tax_inclusive': true,
  'subtotal': 8620.69,
  'tax_total': 1379.31,
  'total': 10000,
  'amount_paid': 0,
  'amount_credited': 0,
  'balance_due': 10000,
  'notes': null,
  'created_at': '2026-12-10T08:00:00Z',
  'updated_at': '2026-12-10T08:00:00Z',
};

InvoicesRepository repositoryFor(
  Future<http.Response> Function(http.Request) handler,
) => InvoicesRepository(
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

void main() {
  group('Invoice models', () {
    test('detail reads lines that sit beside the invoice fields', () {
      final detail = InvoiceDetail.fromJson({
        ...invoiceJson('i1'),
        'items': [
          {
            'id': 'l1',
            'product_id': null,
            'description': 'Delivery',
            'quantity': 1,
            'unit_price': 1000,
            'discount_pct': 0,
            'tax_rate': 0,
            'line_net': 1000,
            'line_tax': 0,
            'line_total': 1000,
          },
        ],
      });
      expect(detail.invoice.isDraft, isTrue);
      expect(detail.invoice.number, isNull);
      expect(detail.invoice.total, 10000); // the server's number, as sent
      expect(detail.items.single.description, 'Delivery');
      expect(detail.items.single.lineTotal, 1000);
    });

    test('open invoices can take payments and be voided', () {
      expect(
        Invoice.fromJson(invoiceJson('a', status: 'issued')).isOpen,
        isTrue,
      );
      expect(
        Invoice.fromJson(invoiceJson('a', status: 'partially_paid')).isOpen,
        isTrue,
      );
      expect(
        Invoice.fromJson(invoiceJson('a', status: 'paid')).isOpen,
        isFalse,
      );
      expect(
        Invoice.fromJson(invoiceJson('a', status: 'void')).isOpen,
        isFalse,
      );
    });
  });

  group('InvoiceInput', () {
    test('leaves out everything the user did not fill in', () {
      const input = InvoiceInput(
        customerId: 'c1',
        taxInclusive: false,
        items: [
          InvoiceItemInput(productId: 'p1', quantity: 2),
          InvoiceItemInput(
            description: 'Delivery',
            quantity: 1,
            unitPrice: 1000,
            taxRate: 0,
          ),
        ],
      );
      final json = input.toJson();
      expect(json.keys.toSet(), {'customer_id', 'tax_inclusive', 'items'});
      final items = json['items'] as List;
      expect(items[0], {'product_id': 'p1', 'quantity': 2});
      expect(items[1], {
        'description': 'Delivery',
        'quantity': 1,
        'unit_price': 1000,
        'tax_rate': 0, // an explicit 0 is sent, not dropped
      });
    });

    test('sends dates, currency and exchange rate when given', () {
      const input = InvoiceInput(
        customerId: 'c1',
        taxInclusive: true,
        issueDate: '2026-12-10',
        dueDate: '2026-12-31',
        currency: 'USD',
        exchangeRate: 1750,
        notes: 'Thank you',
        items: [InvoiceItemInput(productId: 'p1', quantity: 1)],
      );
      final json = input.toJson();
      expect(json['currency'], 'USD');
      expect(json['exchange_rate'], 1750);
      expect(json['tax_inclusive'], true);
      expect(json['issue_date'], '2026-12-10');
    });
  });

  group('InvoicesRepository', () {
    test('list sends the status filter, limit and offset', () async {
      late http.Request seen;
      final repo = repositoryFor((r) async {
        seen = r;
        return jsonResponse(200, [invoiceJson('a', status: 'issued')]);
      });
      final result = await repo.list(status: 'issued', offset: 50);
      expect(seen.url.path, '/sales-invoices');
      expect(seen.url.queryParameters, {
        'status': 'issued',
        'limit': '50',
        'offset': '50',
      });
      expect(result.single.status, 'issued');
    });

    test('list for All sends no status and accepts a null body', () async {
      late http.Request seen;
      final repo = repositoryFor((r) async {
        seen = r;
        return http.Response('null', 200);
      });
      expect(await repo.list(), isEmpty);
      expect(seen.url.queryParameters.containsKey('status'), isFalse);
    });

    test('create returns the new id', () async {
      late http.Request seen;
      final repo = repositoryFor((r) async {
        seen = r;
        return jsonResponse(201, {...invoiceJson('new-id'), 'items': []});
      });
      final id = await repo.create(
        const InvoiceInput(
          customerId: 'c1',
          taxInclusive: false,
          items: [InvoiceItemInput(productId: 'p1', quantity: 2)],
        ),
      );
      expect(id, 'new-id');
      expect(seen.method, 'POST');
      expect(seen.url.path, '/sales-invoices');
    });

    test('issue and void post to their own URLs', () async {
      final seen = <String>[];
      final repo = repositoryFor((r) async {
        seen.add('${r.method} ${r.url.path}');
        return jsonResponse(
          200,
          invoiceJson('i1', status: 'issued', number: 'INV-2026-00001'),
        );
      });
      await repo.issue('i1');
      await repo.voidInvoice('i1');
      expect(seen, [
        'POST /sales-invoices/i1/issue',
        'POST /sales-invoices/i1/void',
      ]);
    });

    test('delete accepts 204 with an empty body', () async {
      final repo = repositoryFor((r) async => http.Response('', 204));
      await repo.delete('i1'); // must not throw
    });

    test('a refused void surfaces the server message', () async {
      final repo = repositoryFor(
        (r) async => jsonResponse(409, {'error': 'invoice has payments'}),
      );
      await expectLater(
        repo.voidInvoice('i1'),
        throwsA(
          isA<Exception>().having(
            (e) => '$e',
            'message',
            'invoice has payments',
          ),
        ),
      );
    });
  });

  group('providers', () {
    const org = MyOrganization(
      id: 'org-1',
      name: 'Acme Traders',
      slug: 'acme-traders',
      baseCurrency: 'MWK',
      role: 'owner',
    );

    test('changing the status chip restarts the list from the top', () async {
      final repo = _FakeInvoicesRepository();
      final container = ProviderContainer(
        overrides: [
          invoicesRepositoryProvider.overrideWithValue(repo),
          currentOrganizationProvider.overrideWithValue(org),
        ],
      );
      addTearDown(container.dispose);

      await container.read(invoicesListProvider.future);
      container.read(invoiceStatusFilterProvider.notifier).set('paid');
      await container.read(invoicesListProvider.future);

      expect(repo.calls, [
        (status: null, offset: 0),
        (status: 'paid', offset: 0),
      ]);
    });

    test(
      'customer names are looked up by id; inactive ones are not choices',
      () async {
        final container = ProviderContainer(
          overrides: [
            allCustomersProvider.overrideWith(
              (ref) async => const [
                Customer(
                  id: 'c1',
                  name: 'Chikondi Traders',
                  creditLimit: 0,
                  paymentTermsDays: 30,
                  isActive: true,
                  createdAt: '',
                  updatedAt: '',
                ),
                Customer(
                  id: 'c2',
                  name: 'Old Customer',
                  creditLimit: 0,
                  paymentTermsDays: 0,
                  isActive: false,
                  createdAt: '',
                  updatedAt: '',
                ),
              ],
            ),
          ],
        );
        addTearDown(container.dispose);

        await container.read(allCustomersProvider.future);
        final names = container.read(customerNamesProvider);
        expect(customerNameFor(names, 'c1'), 'Chikondi Traders');
        expect(customerNameFor(names, 'c2'), 'Old Customer');
        expect(customerNameFor(names, 'zzz'), 'Unknown customer');
        expect(customerNameFor(const {}, 'c1'), '…'); // still loading

        final choices =
            (container.read(customerChoicesProvider) as AsyncData).value
                as List;
        expect(choices.map((c) => c.id), ['c1']);
      },
    );
  });
}

class _FakeInvoicesRepository extends InvoicesRepository {
  _FakeInvoicesRepository()
    : super(
        ApiClient(
          baseUrl: 'http://test',
          token: () => null,
          organizationId: () => null,
          onUnauthorized: () {},
        ),
      );

  final calls = <({String? status, int offset})>[];

  @override
  Future<List<Invoice>> list({String? status, int offset = 0}) async {
    calls.add((status: status, offset: offset));
    return [Invoice.fromJson(invoiceJson('i${calls.length}'))];
  }
}
