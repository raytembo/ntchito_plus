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
import 'package:ntchito_plus/features/customers/customers_repository.dart';
import 'package:ntchito_plus/features/organizations/my_organization.dart';
import 'package:ntchito_plus/features/suppliers/supplier.dart';

Map<String, dynamic> customerJson(String id, {String? phone}) => {
  'id': id,
  'code': null,
  'name': 'Customer $id',
  'email': null,
  'phone': phone,
  'address': null,
  'tax_number': null,
  'credit_limit': 500000,
  'payment_terms_days': 30,
  'currency': null,
  'is_active': true,
  'created_at': '2026-12-10T08:00:00Z',
  'updated_at': '2026-12-10T08:00:00Z',
};

http.Response jsonResponse(int status, Object? body) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

/// A real ApiClient on top of a fake HTTP layer, so the repository is tested
/// against exactly what it would send.
CustomersRepository repositoryFor(
  Future<http.Response> Function(http.Request) handler,
) => CustomersRepository(
  ApiClient(
    baseUrl: 'http://test',
    token: () => 't',
    organizationId: () => 'org-1',
    onUnauthorized: () {},
    client: MockClient(handler),
  ),
);

/// Serves prepared pages in order, so paging can be tested without a network.
class FakeCustomersRepository extends CustomersRepository {
  FakeCustomersRepository(this.pages)
    : super(
        ApiClient(
          baseUrl: 'http://test',
          token: () => null,
          organizationId: () => null,
          onUnauthorized: () {},
        ),
      );

  final List<List<Customer>> pages;
  final offsets = <int>[];

  @override
  Future<List<Customer>> list({String q = '', int offset = 0}) async {
    offsets.add(offset);
    return pages[offsets.length - 1];
  }
}

Customer customer(String id) => Customer.fromJson(customerJson(id));

void main() {
  group('CustomersRepository', () {
    test('list sends search, limit and offset and reads the array', () async {
      late http.Request seen;
      final repo = repositoryFor((r) async {
        seen = r;
        return jsonResponse(200, [customerJson('a'), customerJson('b')]);
      });
      final result = await repo.list(q: 'chi', offset: 50);
      expect(seen.url.queryParameters, {
        'q': 'chi',
        'limit': '50',
        'offset': '50',
      });
      expect(result.map((c) => c.id), ['a', 'b']);
      expect(result.first.creditLimit, 500000);
    });

    test('list accepts a null body as an empty list', () async {
      final repo = repositoryFor((r) async => http.Response('null', 200));
      expect(await repo.list(), isEmpty);
    });

    test('update is a PUT that sends every field, nulls included', () async {
      late http.Request seen;
      final repo = repositoryFor((r) async {
        seen = r;
        return jsonResponse(200, customerJson('a'));
      });
      await repo.update(
        'a',
        const CustomerInput(
          name: 'Chikondi Traders',
          phone: null, // the user cleared the phone box
          creditLimit: 0,
          paymentTermsDays: 14,
          isActive: true,
        ),
      );
      expect(seen.method, 'PUT');
      expect(seen.url.path, '/customers/a');
      final body = jsonDecode(seen.body) as Map<String, dynamic>;
      expect(body.keys.toSet(), {
        'code',
        'name',
        'email',
        'phone',
        'address',
        'tax_number',
        'credit_limit',
        'payment_terms_days',
        'currency',
        'is_active',
      });
      expect(body['phone'], isNull); // cleared, not left out
      expect(body['payment_terms_days'], 14);
    });

    test('delete accepts 204 with an empty body', () async {
      final repo = repositoryFor((r) async => http.Response('', 204));
      await repo.delete('a'); // must not throw
    });
  });

  group('Customer', () {
    test('terms label', () {
      expect(customer('a').termsLabel, '30 days');
      final cash = Customer.fromJson({
        ...customerJson('b'),
        'payment_terms_days': 0,
      });
      expect(cash.termsLabel, 'Due on receipt');
    });

    test('a supplier has no credit limit in what it sends', () {
      const input = SupplierInput(
        name: 'Lilongwe Wholesalers',
        paymentTermsDays: 7,
        isActive: true,
      );
      expect(input.toJson().containsKey('credit_limit'), isFalse);
    });
  });

  group('CustomersListController paging', () {
    const org = MyOrganization(
      id: 'org-1',
      name: 'Acme Traders',
      slug: 'acme-traders',
      baseCurrency: 'MWK',
      role: 'owner',
    );

    ProviderContainer containerFor(FakeCustomersRepository repo) {
      final container = ProviderContainer(
        overrides: [
          customersRepositoryProvider.overrideWithValue(repo),
          currentOrganizationProvider.overrideWithValue(org),
        ],
      );
      addTearDown(container.dispose);
      return container;
    }

    CustomersListState stateOf(ProviderContainer container) => (container.read(
      customersListProvider,
    ) as AsyncData<CustomersListState>).value;

    test(
      'loads the next page without duplicates and stops at the end',
      () async {
        final firstPage = [for (var i = 0; i < 50; i++) customer('c$i')];
        // The second page repeats c49 (a customer was added meanwhile).
        final secondPage = [customer('c49'), customer('c50'), customer('c51')];
        final repo = FakeCustomersRepository([firstPage, secondPage]);
        final container = containerFor(repo);

        await container.read(customersListProvider.future);
        expect(stateOf(container).hasMore, isTrue);

        await container.read(customersListProvider.notifier).loadMore();
        final state = stateOf(container);
        final ids = state.items.map((c) => c.id).toList();
        expect(ids.length, 52);
        expect(ids.toSet().length, 52); // no duplicates
        expect(state.hasMore, isFalse); // fewer than 50 came back
        expect(repo.offsets, [0, 50]);

        // Nothing more to load: no extra request.
        await container.read(customersListProvider.notifier).loadMore();
        expect(repo.offsets, [0, 50]);
      },
    );

    test('a short first page means there is no more to load', () async {
      final repo = FakeCustomersRepository([
        [for (var i = 0; i < 20; i++) customer('c$i')],
      ]);
      final container = containerFor(repo);
      await container.read(customersListProvider.future);
      expect(stateOf(container).hasMore, isFalse);
    });
  });
}
