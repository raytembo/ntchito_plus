import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
// Change "ntchito_plus_app" if your Flutter package has a different name.
import 'package:ntchito_plus/core/api/api_client.dart';
import 'package:ntchito_plus/core/session/session.dart';
import 'package:ntchito_plus/features/catalog/categories/category.dart';
import 'package:ntchito_plus/features/catalog/products/product.dart';
import 'package:ntchito_plus/features/catalog/products/products_providers.dart';
import 'package:ntchito_plus/features/catalog/products/products_repository.dart';
import 'package:ntchito_plus/features/catalog/tax_rates/tax_rate.dart';
import 'package:ntchito_plus/features/catalog/tax_rates/tax_rates_providers.dart';
import 'package:ntchito_plus/features/catalog/warehouses/warehouse.dart';
import 'package:ntchito_plus/features/organizations/my_organization.dart';

Map<String, dynamic> productJson(String id) => {
  'id': id,
  'category_id': 'cat-1',
  'tax_rate_id': 'tax-1',
  'sku': 'SKU-$id',
  'barcode': null,
  'name': 'Product $id',
  'description': null,
  'unit': 'each',
  'cost_price': 800,
  'sale_price': 1250.5,
  'track_stock': true,
  'reorder_level': 5,
  'is_active': true,
  'created_at': '2026-12-10T08:00:00Z',
  'updated_at': '2026-12-10T08:00:00Z',
};

ApiClient clientFor(Future<http.Response> Function(http.Request) handler) =>
    ApiClient(
      baseUrl: 'http://test',
      token: () => 't',
      organizationId: () => 'org-1',
      onUnauthorized: () {},
      client: MockClient(handler),
    );

/// Records every list call so the test can check what the controller asked for.
class FakeProductsRepository extends ProductsRepository {
  FakeProductsRepository()
    : super(
        ApiClient(
          baseUrl: 'http://test',
          token: () => null,
          organizationId: () => null,
          onUnauthorized: () {},
        ),
      );

  final calls = <({String q, String? categoryId, int offset})>[];

  @override
  Future<List<Product>> list({
    String q = '',
    String? categoryId,
    int offset = 0,
  }) async {
    calls.add((q: q, categoryId: categoryId, offset: offset));
    return [Product.fromJson(productJson('p${calls.length}'))];
  }
}

void main() {
  group('Product', () {
    test('reads the API fields', () {
      final product = Product.fromJson(productJson('a'));
      expect(product.salePrice, 1250.5);
      expect(product.reorderLevel, 5);
      expect(product.categoryId, 'cat-1');
    });

    test('sends every field and clears optional ones with null', () {
      const input = ProductInput(
        sku: 'SKU-1',
        name: 'Maize flour 10kg',
        unit: 'each',
        costPrice: 0,
        salePrice: 9500,
        trackStock: true,
        reorderLevel: 0,
        isActive: true,
      );
      final json = input.toJson();
      expect(json.keys.toSet(), {
        'category_id',
        'tax_rate_id',
        'sku',
        'barcode',
        'name',
        'description',
        'unit',
        'cost_price',
        'sale_price',
        'track_stock',
        'reorder_level',
        'is_active',
      });
      expect(json['category_id'], isNull); // cleared, not left out
      expect(json['tax_rate_id'], isNull);
    });
  });

  group('ProductsRepository', () {
    test('list sends search, category filter, limit and offset', () async {
      late http.Request seen;
      final repo = ProductsRepository(
        clientFor((r) async {
          seen = r;
          return http.Response(jsonEncode([productJson('a')]), 200);
        }),
      );
      final result = await repo.list(
        q: 'flour',
        categoryId: 'cat-1',
        offset: 50,
      );
      expect(seen.url.path, '/products');
      expect(seen.url.queryParameters, {
        'q': 'flour',
        'category_id': 'cat-1',
        'limit': '50',
        'offset': '50',
      });
      expect(result.single.sku, 'SKU-a');
    });

    test('no filter means no category_id and no q are sent', () async {
      late http.Request seen;
      final repo = ProductsRepository(
        clientFor((r) async {
          seen = r;
          return http.Response('null', 200);
        }),
      );
      expect(await repo.list(), isEmpty);
      expect(seen.url.queryParameters.containsKey('category_id'), isFalse);
      expect(seen.url.queryParameters.containsKey('q'), isFalse);
    });
  });

  group('Other catalog models', () {
    test('tax rate keeps the percent as typed', () {
      final rate = TaxRate.fromJson({
        'id': 't1',
        'name': 'VAT',
        'rate': 16.5,
        'is_default': true,
        'is_active': true,
      });
      expect(rate.rate, 16.5);
      const input = TaxRateInput(
        name: 'VAT',
        rate: 16.5,
        isDefault: true,
        isActive: true,
      );
      expect(input.toJson(), {
        'name': 'VAT',
        'rate': 16.5,
        'is_default': true,
        'is_active': true,
      });
    });

    test('category with no parent sends parent_id null', () {
      expect(const CategoryInput(name: 'Drinks').toJson(), {
        'parent_id': null,
        'name': 'Drinks',
      });
    });

    test('warehouse sends an empty address as null', () {
      const input = WarehouseInput(
        code: 'LL1',
        name: 'Lilongwe depot',
        isDefault: true,
        isActive: true,
      );
      expect(input.toJson()['address'], isNull);
      expect(input.toJson().keys.length, 5);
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

    test(
      'changing the category filter restarts the list from the top',
      () async {
        final repo = FakeProductsRepository();
        final container = ProviderContainer(
          overrides: [
            productsRepositoryProvider.overrideWithValue(repo),
            currentOrganizationProvider.overrideWithValue(org),
          ],
        );
        addTearDown(container.dispose);

        await container.read(productsListProvider.future);
        container.read(productCategoryFilterProvider.notifier).set('cat-1');
        await container.read(productsListProvider.future);

        expect(repo.calls.length, 2);
        expect(repo.calls[0].categoryId, isNull);
        expect(repo.calls[1].categoryId, 'cat-1');
        expect(repo.calls[1].offset, 0);
      },
    );

    test('tax rate choices show the name and the percent', () async {
      final container = ProviderContainer(
        overrides: [
          taxRatesProvider.overrideWith(
            (ref) async => const [
              TaxRate(
                id: 't1',
                name: 'VAT',
                rate: 16.5,
                isDefault: true,
                isActive: true,
              ),
            ],
          ),
        ],
      );
      addTearDown(container.dispose);

      await container.read(taxRatesProvider.future);
      final choices = container.read(taxRateChoicesProvider);
      final list = (choices as AsyncData).value as List;
      expect(list.single.id, 't1');
      expect(list.single.label, 'VAT (16.5%)');
    });
  });
}
