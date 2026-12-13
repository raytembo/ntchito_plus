import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ntchito_plus/core/api/api_client.dart';
import 'package:ntchito_plus/core/api/api_exception.dart';
import 'package:ntchito_plus/core/session/session.dart';
import 'package:ntchito_plus/core/session/session_storage.dart';
import 'package:ntchito_plus/features/accounts/accounts_repository.dart';
import 'package:ntchito_plus/features/accounts/ledger_account.dart';
import 'package:ntchito_plus/features/auth/auth_controller.dart';
import 'package:ntchito_plus/features/auth/auth_repository.dart';
import 'package:ntchito_plus/features/auth/user.dart';
import 'package:ntchito_plus/features/organizations/member.dart';
import 'package:ntchito_plus/features/organizations/members_repository.dart';
import 'package:ntchito_plus/features/organizations/my_organization.dart';
import 'package:ntchito_plus/features/organizations/organization.dart';
import 'package:ntchito_plus/features/organizations/organizations_repository.dart';
import 'package:ntchito_plus/features/sales/invoices/invoices_repository.dart';

ApiClient clientFor(Future<http.Response> Function(http.Request) handler) =>
    ApiClient(
      baseUrl: 'http://test',
      token: () => 't',
      organizationId: () => 'org-1',
      onUnauthorized: () {},
      client: MockClient(handler),
    );

http.Response jsonResponse(int status, Object? body) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

Map<String, dynamic> organizationJson() => {
  'id': 'org-1',
  'name': 'Acme Traders',
  'slug': 'acme-traders',
  'country': 'MW',
  'base_currency': 'MWK',
  'tax_number': 'TPIN123',
  'phone': null,
  'email': null,
  'address': 'Lilongwe',
  'fiscal_year_start_month': 7,
  'allow_negative_stock': true,
  'status': 'active',
  'created_at': '2026-12-01T08:00:00Z',
};

void main() {
  group('Organization settings', () {
    test('reads every field', () {
      final org = Organization.fromJson(organizationJson());
      expect(org.fiscalYearStartMonth, 7);
      expect(org.allowNegativeStock, isTrue);
      expect(org.taxNumber, 'TPIN123');
      expect(org.phone, isNull);
    });

    test('PUT sends every editable field and never the slug or currency', () async {
      late http.Request seen;
      final repo = OrganizationsRepository(
        clientFor((r) async {
          seen = r;
          return jsonResponse(200, organizationJson());
        }),
      );
      await repo.update(
        const OrganizationInput(
          name: 'Acme Traders Ltd',
          country: 'MW',
          taxNumber: 'TPIN123',
          phone: null, // cleared by the user
          fiscalYearStartMonth: 7,
          allowNegativeStock: false,
        ),
      );
      expect(seen.method, 'PUT');
      expect(seen.url.path, '/organization');
      final body = jsonDecode(seen.body) as Map<String, dynamic>;
      expect(body.keys.toSet(), {
        'name',
        'country',
        'tax_number',
        'phone',
        'email',
        'address',
        'fiscal_year_start_month',
        'allow_negative_stock',
      });
      expect(body['phone'], isNull); // cleared, not left out
      expect(body['tax_number'], 'TPIN123'); // untouched, still sent
      expect(body['fiscal_year_start_month'], 7);
    });
  });

  group('Members', () {
    test('reads a member and labels the role', () {
      final member = Member.fromJson({
        'user_id': 'u1',
        'email': 'chikondi@example.mw',
        'full_name': 'Chikondi Banda',
        'role': 'viewer',
        'status': 'active',
      });
      expect(memberRoleLabel(member.role), 'Viewer');
      expect(member.statusLabel, 'Active');
    });

    test('add posts the email and role', () async {
      late http.Request seen;
      final repo = MembersRepository(
        clientFor((r) async {
          seen = r;
          return jsonResponse(201, {'user_id': 'u2'});
        }),
      );
      await repo.add(email: 'new@example.mw', role: 'viewer');
      expect(seen.method, 'POST');
      expect(seen.url.path, '/members');
      expect(jsonDecode(seen.body), {'email': 'new@example.mw', 'role': 'viewer'});
    });

    test('the server message is kept when the person has no account', () async {
      final repo = MembersRepository(
        clientFor((r) async => jsonResponse(404, {'error': 'no user with this email'})),
      );
      await expectLater(
        repo.add(email: 'nobody@example.mw', role: 'staff'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.status, 'status', 404)
              .having((e) => e.message, 'message', 'no user with this email'),
        ),
      );
    });

    test('only owners can add an owner: the 403 message is kept', () async {
      final repo = MembersRepository(
        clientFor((r) async => jsonResponse(403, {'error': 'only an owner can add an owner'})),
      );
      await expectLater(
        repo.add(email: 'a@example.mw', role: 'owner'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            'only an owner can add an owner',
          ),
        ),
      );
    });
  });

  group('Accounts', () {
    test('type label is readable', () {
      final account = LedgerAccount.fromJson({
        'id': 'a1',
        'code': '5100',
        'name': 'Cost of goods',
        'type': 'cost_of_sales',
        'is_active': true,
      });
      expect(account.typeLabel, 'Cost of sales');
    });

    test('all() keeps loading until a page is short', () async {
      final offsets = <String>[];
      final repo = AccountsRepository(
        clientFor((r) async {
          final offset = r.url.queryParameters['offset']!;
          offsets.add(offset);
          final count = offset == '0' ? 200 : 15;
          return jsonResponse(200, [
            for (var i = 0; i < count; i++)
              {
                'id': 'a$offset-$i',
                'code': '$i',
                'name': 'Account $i',
                'type': 'asset',
                'is_active': true,
              },
          ]);
        }),
      );
      final accounts = await repo.all();
      expect(accounts.length, 215);
      expect(offsets, ['0', '200']);
    });
  });

  test('recent invoices asks for just 5', () async {
    late http.Request seen;
    final repo = InvoicesRepository(
      clientFor((r) async {
        seen = r;
        return http.Response('null', 200);
      }),
    );
    expect(await repo.recent(), isEmpty);
    expect(seen.url.path, '/sales-invoices');
    expect(seen.url.queryParameters['limit'], '5');
  });

  test('renaming the organization keeps it selected', () async {
    const user = User(id: 'u1', email: 'ray@example.mw', fullName: 'Ray Tembo');
    final auth = _FakeAuthRepository(['Acme Traders', 'Acme Traders Ltd']);
    final container = ProviderContainer(
      overrides: [
        sessionStorageProvider.overrideWithValue(_FakeStorage()),
        authRepositoryProvider.overrideWithValue(auth),
      ],
    );
    addTearDown(container.dispose);

    final first = await container.read(authControllerProvider.future);
    expect(first!.current!.name, 'Acme Traders');
    expect(first.user.id, user.id);

    await container.read(authControllerProvider.notifier).reloadAccount();
    final account = accountOf(container.read(authControllerProvider))!;
    expect(account.current!.id, 'o1'); // still selected
    expect(account.current!.name, 'Acme Traders Ltd'); // new name
    expect(container.read(sessionProvider).organizationId, 'o1');
  });
}

class _FakeStorage extends SessionStorage {
  @override
  Future<String?> readToken() async => 'token';

  @override
  Future<String?> readOrganizationId() async => 'o1';

  @override
  Future<void> clearAll() async {}
}

class _FakeAuthRepository extends AuthRepository {
  _FakeAuthRepository(this.names)
    : super(
        ApiClient(
          baseUrl: 'http://test',
          token: () => null,
          organizationId: () => null,
          onUnauthorized: () {},
        ),
      );

  final List<String> names;
  var _calls = 0;

  @override
  Future<MeResult> me() async => MeResult(
    user: const User(id: 'u1', email: 'ray@example.mw', fullName: 'Ray Tembo'),
    organizations: [
      MyOrganization(
        id: 'o1',
        name: names[_calls++],
        slug: 'acme-traders',
        baseCurrency: 'MWK',
        role: 'owner',
      ),
    ],
  );
}
