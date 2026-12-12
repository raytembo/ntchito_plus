import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
// Change "ntchito_plus_app" if your Flutter package has a different name.
import 'package:ntchito_plus/core/api/api_client.dart';
import 'package:ntchito_plus/core/session/session.dart';
import 'package:ntchito_plus/features/catalog/products/product.dart';
import 'package:ntchito_plus/features/catalog/products/products_providers.dart';
import 'package:ntchito_plus/features/organizations/my_organization.dart';
import 'package:ntchito_plus/features/stock/stock_level.dart';
import 'package:ntchito_plus/features/stock/stock_movement.dart';
import 'package:ntchito_plus/features/stock/stock_providers.dart';
import 'package:ntchito_plus/features/stock/stock_repository.dart';

Map<String, dynamic> levelJson(String productId, String warehouseId) => {
  'product_id': productId,
  'sku': 'SKU-$productId',
  'product_name': 'Product $productId',
  'warehouse_id': warehouseId,
  'warehouse_code': 'LL1',
  'quantity': 20,
  'avg_cost': 850.5,
  'updated_at': '2026-12-10T08:00:00Z',
};

Map<String, dynamic> productJson(
  String id, {
  required bool trackStock,
  num reorder = 0,
}) => {
  'id': id,
  'sku': 'SKU-$id',
  'name': 'Product $id',
  'unit': 'each',
  'cost_price': 800,
  'sale_price': 1000,
  'track_stock': trackStock,
  'reorder_level': reorder,
  'is_active': true,
  'created_at': '2026-12-10T08:00:00Z',
  'updated_at': '2026-12-10T08:00:00Z',
};

StockRepository repositoryFor(
  Future<http.Response> Function(http.Request) handler,
) => StockRepository(
  ApiClient(
    baseUrl: 'http://test',
    token: () => 't',
    organizationId: () => 'org-1',
    onUnauthorized: () {},
    client: MockClient(handler),
  ),
);

void main() {
  group('StockRepository', () {
    test('levels sends the warehouse filter, limit and offset', () async {
      late http.Request seen;
      final repo = repositoryFor((r) async {
        seen = r;
        return http.Response(jsonEncode([levelJson('p1', 'w1')]), 200);
      });
      final levels = await repo.levels(warehouseId: 'w1', offset: 50);
      expect(seen.url.path, '/stock-levels');
      expect(seen.url.queryParameters, {
        'warehouse_id': 'w1',
        'limit': '50',
        'offset': '50',
      });
      expect(levels.single.avgCost, 850.5);
    });

    test('levels without a filter sends no warehouse_id', () async {
      late http.Request seen;
      final repo = repositoryFor((r) async {
        seen = r;
        return http.Response('null', 200);
      });
      expect(await repo.levels(), isEmpty);
      expect(seen.url.queryParameters.containsKey('warehouse_id'), isFalse);
    });

    test('movements asks for one product in one warehouse', () async {
      late http.Request seen;
      final repo = repositoryFor((r) async {
        seen = r;
        return http.Response('[]', 200);
      });
      await repo.movements(productId: 'p1', warehouseId: 'w1');
      expect(seen.url.path, '/stock-movements');
      expect(seen.url.queryParameters['product_id'], 'p1');
      expect(seen.url.queryParameters['warehouse_id'], 'w1');
    });

    test('adjust posts the body and surfaces 409 as an ApiException', () async {
      late http.Request seen;
      final repo = repositoryFor((r) async {
        seen = r;
        return http.Response(
          jsonEncode({'error': 'not enough stock'}),
          409,
          headers: {'content-type': 'application/json'},
        );
      });
      await expectLater(
        repo.adjust(
          const StockAdjustmentInput(
            productId: 'p1',
            warehouseId: 'w1',
            quantity: -50,
          ),
        ),
        throwsA(
          isA<Exception>().having((e) => '$e', 'message', 'not enough stock'),
        ),
      );
      expect(seen.method, 'POST');
      expect(seen.url.path, '/stock-adjustments');
    });
  });

  group('StockAdjustmentInput', () {
    test('In keeps the quantity positive and sends the cost and note', () {
      const input = StockAdjustmentInput(
        productId: 'p1',
        warehouseId: 'w1',
        quantity: 10,
        unitCost: 800,
        note: 'Opening stock',
      );
      expect(input.toJson(), {
        'product_id': 'p1',
        'warehouse_id': 'w1',
        'quantity': 10,
        'unit_cost': 800,
        'note': 'Opening stock',
      });
    });

    test('Out is negative and leaves out empty cost and note', () {
      const input = StockAdjustmentInput(
        productId: 'p1',
        warehouseId: 'w1',
        quantity: -5,
      );
      final json = input.toJson();
      expect(json['quantity'], -5);
      expect(json.containsKey('unit_cost'), isFalse);
      expect(json.containsKey('note'), isFalse);
    });
  });

  group('StockMovement', () {
    StockMovement movement(num quantity, String type) =>
        StockMovement.fromJson({
          'id': 'm1',
          'product_id': 'p1',
          'warehouse_id': 'w1',
          'movement_type': type,
          'quantity': quantity,
          'unit_cost': 800,
          'created_at': '2026-12-10T08:00:00Z',
        });

    test('sign decides in or out', () {
      expect(movement(10, 'adjustment_in').isIn, isTrue);
      expect(movement(-5, 'adjustment_out').isIn, isFalse);
    });

    test('type label is readable', () {
      expect(movement(10, 'adjustment_in').typeLabel, 'Adjustment in');
      expect(movement(10, '').typeLabel, 'Movement');
    });
  });

  group('providers', () {
    test('only products that track stock can be adjusted', () async {
      final container = ProviderContainer(
        overrides: [
          allProductsProvider.overrideWith(
            (ref) async => [
              Product.fromJson(productJson('goods', trackStock: true)),
              Product.fromJson(productJson('service', trackStock: false)),
            ],
          ),
        ],
      );
      addTearDown(container.dispose);

      await container.read(allProductsProvider.future);
      final choices = container.read(trackedProductChoicesProvider);
      final list = (choices as AsyncData).value as List;
      expect(list.map((c) => c.id), ['goods']);
    });

    test('reorder levels are looked up by product id', () async {
      final container = ProviderContainer(
        overrides: [
          allProductsProvider.overrideWith(
            (ref) async => [
              Product.fromJson(productJson('a', trackStock: true, reorder: 5)),
            ],
          ),
        ],
      );
      addTearDown(container.dispose);

      await container.read(allProductsProvider.future);
      expect(container.read(reorderLevelsProvider), {'a': 5.0});
    });

    test('changing the warehouse filter restarts the levels list', () async {
      final repo = _FakeStockRepository();
      const org = MyOrganization(
        id: 'org-1',
        name: 'Acme Traders',
        slug: 'acme-traders',
        baseCurrency: 'MWK',
        role: 'owner',
      );
      final container = ProviderContainer(
        overrides: [
          stockRepositoryProvider.overrideWithValue(repo),
          currentOrganizationProvider.overrideWithValue(org),
        ],
      );
      addTearDown(container.dispose);

      await container.read(stockLevelsProvider.future);
      container.read(stockWarehouseFilterProvider.notifier).set('w1');
      await container.read(stockLevelsProvider.future);

      expect(repo.calls, [
        (warehouseId: null, offset: 0),
        (warehouseId: 'w1', offset: 0),
      ]);
    });
  });
}

class _FakeStockRepository extends StockRepository {
  _FakeStockRepository()
    : super(
        ApiClient(
          baseUrl: 'http://test',
          token: () => null,
          organizationId: () => null,
          onUnauthorized: () {},
        ),
      );

  final calls = <({String? warehouseId, int offset})>[];

  @override
  Future<List<StockLevel>> levels({String? warehouseId, int offset = 0}) async {
    calls.add((warehouseId: warehouseId, offset: offset));
    return [StockLevel.fromJson(levelJson('p${calls.length}', 'w1'))];
  }
}
