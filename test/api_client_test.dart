import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
// Change "ntchito_plus_app" if your Flutter package has a different name.
import 'package:ntchito_plus/core/api/api_client.dart';
import 'package:ntchito_plus/core/api/api_exception.dart';

ApiClient clientFor(
  Future<http.Response> Function(http.Request) handler, {
  String? token,
  String? organizationId,
  void Function()? onUnauthorized,
}) {
  return ApiClient(
    baseUrl: 'http://test',
    token: () => token,
    organizationId: () => organizationId,
    onUnauthorized: onUnauthorized ?? () {},
    client: MockClient(handler),
  );
}

http.Response json(int status, Object body) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

void main() {
  test('sends token and organization headers when present', () async {
    late http.Request seen;
    final api = clientFor(
      (r) async {
        seen = r;
        return json(200, []);
      },
      token: 'abc',
      organizationId: 'org-1',
    );
    await api.get('/customers', query: {'q': 'chi', 'offset': ''});
    expect(seen.headers['Authorization'], 'Bearer abc');
    expect(seen.headers['X-Organization-ID'], 'org-1');
    expect(
      seen.url.toString(),
      'http://test/customers?q=chi',
    ); // empty value dropped
  });

  test('sends no auth headers when there is no session', () async {
    late http.Request seen;
    final api = clientFor((r) async {
      seen = r;
      return json(200, {});
    });
    await api.post('/auth/login', {'email': 'a@b.mw'});
    expect(seen.headers.containsKey('Authorization'), isFalse);
    expect(seen.headers.containsKey('X-Organization-ID'), isFalse);
    expect(jsonDecode(seen.body), {'email': 'a@b.mw'});
  });

  test('204 with an empty body returns null', () async {
    final api = clientFor((r) async => http.Response('', 204));
    expect(await api.delete('/customers/1'), isNull);
  });

  test('error body message is used as is', () async {
    final api = clientFor(
      (r) async => json(409, {'error': 'sku already exists'}),
    );
    expect(
      () => api.post('/products', {}),
      throwsA(
        isA<ApiException>()
            .having((e) => e.status, 'status', 409)
            .having((e) => e.message, 'message', 'sku already exists'),
      ),
    );
  });

  test('500 shows the friendly server message', () async {
    final api = clientFor((r) async => json(500, {'error': 'pq: boom'}));
    expect(
      () => api.get('/x'),
      throwsA(
        isA<ApiException>().having(
          (e) => e.message,
          'message',
          'The server had a problem. Try again in a moment.',
        ),
      ),
    );
  });

  test('401 calls onUnauthorized, unless told not to', () async {
    var calls = 0;
    final api = clientFor(
      (r) async => json(401, {'error': 'invalid email or password'}),
      onUnauthorized: () => calls++,
    );
    await expectLater(api.get('/me'), throwsA(isA<ApiException>()));
    expect(calls, 1);
    await expectLater(
      api.post('/auth/login', {}, handleUnauthorized: false),
      throwsA(
        isA<ApiException>().having(
          (e) => e.message,
          'message',
          'invalid email or password',
        ),
      ),
    );
    expect(calls, 1);
  });

  test('network failure becomes ApiException with status 0', () async {
    final api = clientFor((r) async => throw const SocketException('down'));
    expect(
      () => api.get('/health'),
      throwsA(
        isA<ApiException>()
            .having((e) => e.status, 'status', 0)
            .having((e) => e.isNetwork, 'isNetwork', true)
            .having(
              (e) => e.message,
              'message',
              'Cannot reach the server. Check your connection and try again.',
            ),
      ),
    );
  });
}
