import 'dart:async';

import 'package:flutter_riverpod/misc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:ntchito_plus/core/api/api_client.dart';
import 'package:ntchito_plus/core/api/api_exception.dart';
import 'package:ntchito_plus/core/session/session.dart';
import 'package:ntchito_plus/core/session/session_storage.dart';
import 'package:ntchito_plus/core/theme/app_theme.dart';
import 'package:ntchito_plus/features/auth/auth_repository.dart';
import 'package:ntchito_plus/features/auth/login_page.dart';
import 'package:ntchito_plus/features/auth/user.dart';
import 'package:ntchito_plus/features/customers/customer.dart';
import 'package:ntchito_plus/features/customers/customer_form_page.dart';
import 'package:ntchito_plus/features/customers/customers_providers.dart';
import 'package:ntchito_plus/features/customers/customers_repository.dart';
import 'package:ntchito_plus/features/organizations/my_organization.dart';

ApiClient _unusedClient() => ApiClient(
  baseUrl: 'http://test',
  token: () => null,
  organizationId: () => null,
  onUnauthorized: () {},
);

/// No saved session: the app starts signed out and nothing touches the phone.
class _SignedOutStorage extends SessionStorage {
  @override
  Future<String?> readToken() async => null;

  @override
  Future<String?> readOrganizationId() async => null;

  @override
  Future<void> saveToken(String token) async {}

  @override
  Future<void> clearAll() async {}
}

class _FakeAuthRepository extends AuthRepository {
  _FakeAuthRepository({this.loginError}) : super(_unusedClient());

  final ApiException? loginError;
  int logins = 0;

  @override
  Future<LoginResult> login({required String email, required String password}) async {
    logins++;
    if (loginError != null) throw loginError!;
    return const LoginResult(
      token: 't',
      user: User(id: 'u1', email: 'ray@example.mw', fullName: 'Ray Tembo'),
    );
  }

  @override
  Future<MeResult> me() async => const MeResult(
    user: User(id: 'u1', email: 'ray@example.mw', fullName: 'Ray Tembo'),
    organizations: [
      MyOrganization(
        id: 'o1',
        name: 'Acme Traders',
        slug: 'acme-traders',
        baseCurrency: 'MWK',
        role: 'owner',
      ),
    ],
  );
}

/// Records what the form sends. A [gate] holds the answer back, so a test can
/// tap while a save is still running.
class _FakeCustomersRepository extends CustomersRepository {
  _FakeCustomersRepository({this.error, this.gate}) : super(_unusedClient());

  final ApiException? error;
  final Completer<void>? gate;
  final created = <CustomerInput>[];

  @override
  Future<Customer> create(CustomerInput input) async {
    created.add(input);
    await gate?.future;
    if (error != null) throw error!;
    return Customer(
      id: 'c1',
      name: input.name,
      creditLimit: input.creditLimit,
      paymentTermsDays: input.paymentTermsDays,
      isActive: input.isActive,
      createdAt: '2026-12-10T08:00:00Z',
      updatedAt: '2026-12-10T08:00:00Z',
    );
  }
}

/// A 360 x 640 dp phone, optionally with large text.
void _smallPhone(WidgetTester tester) {
  tester.view.physicalSize = const Size(360, 640);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

Widget _app(GoRouter router, List<Override> overrides, {double textScale = 1.0}) {
  return ProviderScope(
    overrides: overrides,
    child: MaterialApp.router(
      theme: AppTheme.light,
      routerConfig: router,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
    ),
  );
}

GoRouter _loginRouter() => GoRouter(
  initialLocation: '/login',
  routes: [
    GoRoute(path: '/login', builder: (context, state) => const LoginPage()),
    GoRoute(
      path: '/signup',
      builder: (context, state) => const Scaffold(body: Text('Sign up screen')),
    ),
  ],
);

GoRouter _customerRouter() => GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => Scaffold(
        body: Center(
          child: Builder(
            builder: (context) => FilledButton(
              onPressed: () => context.push('/form'),
              child: const Text('Open form'),
            ),
          ),
        ),
      ),
    ),
    GoRoute(path: '/form', builder: (context, state) => const CustomerFormPage()),
  ],
);

Future<void> _openCustomerForm(WidgetTester tester) async {
  await tester.tap(find.text('Open form'));
  await tester.pumpAndSettle();
}

Future<void> _tapCreateCustomer(WidgetTester tester) async {
  await tester.scrollUntilVisible(
    find.text('Create customer'),
    300,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.tap(find.text('Create customer'));
}

void main() {
  group('Login form', () {
    List<Override> overrides(_FakeAuthRepository auth) => [
      sessionStorageProvider.overrideWithValue(_SignedOutStorage()),
      authRepositoryProvider.overrideWithValue(auth),
    ];

    testWidgets('empty form asks for both fields and sends nothing', (tester) async {
      final auth = _FakeAuthRepository();
      await tester.pumpWidget(_app(_loginRouter(), overrides(auth)));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Sign in'));
      await tester.pump();

      expect(find.text('Enter your email.'), findsOneWidget);
      expect(find.text('Enter your password.'), findsOneWidget);
      expect(auth.logins, 0);
    });

    testWidgets('wrong password shows the server message and keeps what was typed', (tester) async {
      final auth = _FakeAuthRepository(
        loginError: const ApiException(401, 'invalid email or password'),
      );
      await tester.pumpWidget(_app(_loginRouter(), overrides(auth)));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).at(0), 'ray@example.mw');
      await tester.enterText(find.byType(TextFormField).at(1), 'secret-password');
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();

      expect(find.text('invalid email or password'), findsOneWidget);
      expect(find.text('ray@example.mw'), findsOneWidget); // typed email kept
      final button = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Sign in'),
      );
      expect(button.onPressed, isNotNull); // can try again
    });

    testWidgets('no connection shows the offline message with Retry', (tester) async {
      final auth = _FakeAuthRepository(
        loginError: const ApiException(
          0,
          'Cannot reach the server. Check your connection and try again.',
        ),
      );
      await tester.pumpWidget(_app(_loginRouter(), overrides(auth)));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).at(0), 'ray@example.mw');
      await tester.enterText(find.byType(TextFormField).at(1), 'secret-password');
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();

      expect(
        find.text('Cannot reach the server. Check your connection and try again.'),
        findsOneWidget,
      );
      expect(find.text('Retry'), findsOneWidget);
    });

    testWidgets('fits a 360dp screen at 1.3x text', (tester) async {
      _smallPhone(tester);
      await tester.pumpWidget(
        _app(_loginRouter(), overrides(_FakeAuthRepository()), textScale: 1.3),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull); // an overflow would show up here
      expect(find.text('Sign in'), findsOneWidget);
    });
  });

  group('Customer form', () {
    testWidgets('the name is required', (tester) async {
      final repo = _FakeCustomersRepository();
      await tester.pumpWidget(
        _app(_customerRouter(), [customersRepositoryProvider.overrideWithValue(repo)]),
      );
      await _openCustomerForm(tester);

      await _tapCreateCustomer(tester);
      await tester.pump();

      expect(find.text('Enter the name.'), findsOneWidget);
      expect(repo.created, isEmpty);
    });

    testWidgets('saves with only a name, then returns to the previous screen', (tester) async {
      final repo = _FakeCustomersRepository();
      await tester.pumpWidget(
        _app(_customerRouter(), [customersRepositoryProvider.overrideWithValue(repo)]),
      );
      await _openCustomerForm(tester);

      await tester.enterText(find.byType(TextFormField).first, 'Chikondi Traders');
      await _tapCreateCustomer(tester);
      await tester.pumpAndSettle();

      expect(repo.created.length, 1);
      final sent = repo.created.single;
      expect(sent.name, 'Chikondi Traders');
      expect(sent.phone, isNull); // an empty box is sent as null
      expect(sent.creditLimit, 0);
      expect(sent.paymentTermsDays, 0);
      expect(sent.isActive, isTrue);
      expect(find.text('Open form'), findsOneWidget); // back on the first screen
      expect(find.text('Customer saved.'), findsOneWidget);
    });

    testWidgets('a server error is shown and the typed name is kept', (tester) async {
      final repo = _FakeCustomersRepository(
        error: const ApiException(409, 'customer code already used'),
      );
      await tester.pumpWidget(
        _app(_customerRouter(), [customersRepositoryProvider.overrideWithValue(repo)]),
      );
      await _openCustomerForm(tester);

      await tester.enterText(find.byType(TextFormField).first, 'Chikondi Traders');
      await _tapCreateCustomer(tester);
      await tester.pumpAndSettle();

      expect(find.text('customer code already used'), findsOneWidget);
      expect(find.text('Chikondi Traders'), findsOneWidget); // input kept
      final button = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(button.onPressed, isNotNull); // can fix it and save again
    });

    testWidgets('a second tap while saving does not send a second request', (tester) async {
      final gate = Completer<void>();
      final repo = _FakeCustomersRepository(gate: gate);
      await tester.pumpWidget(
        _app(_customerRouter(), [customersRepositoryProvider.overrideWithValue(repo)]),
      );
      await _openCustomerForm(tester);

      await tester.enterText(find.byType(TextFormField).first, 'Chikondi Traders');
      await _tapCreateCustomer(tester);
      await tester.pump(); // the request is now running

      await tester.tap(find.byType(FilledButton)); // impatient second tap
      await tester.pump();
      expect(repo.created.length, 1);

      gate.complete();
      await tester.pumpAndSettle();
      expect(repo.created.length, 1);
    });

    testWidgets('fits a 360dp screen at 1.3x text from top to bottom', (tester) async {
      _smallPhone(tester);
      final repo = _FakeCustomersRepository();
      await tester.pumpWidget(
        _app(
          _customerRouter(),
          [customersRepositoryProvider.overrideWithValue(repo)],
          textScale: 1.3,
        ),
      );
      await _openCustomerForm(tester);

      for (var i = 0; i < 10; i++) {
        await tester.drag(find.byType(ListView), const Offset(0, -300));
        await tester.pump();
      }
      expect(tester.takeException(), isNull);
    });
  });
}
