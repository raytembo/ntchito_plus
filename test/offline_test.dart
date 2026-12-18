import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ntchito_plus/core/api/api_client.dart';
import 'package:ntchito_plus/core/api/api_exception.dart';
import 'package:ntchito_plus/core/config.dart';

ApiClient clientThrowing(Object error) => ApiClient(
  baseUrl: 'http://test',
  token: () => null,
  organizationId: () => null,
  onUnauthorized: () {},
  client: MockClient((http.Request request) async => throw error),
);

const _offline = 'Cannot reach the server. Check your connection and try again.';

void main() {
  group('offline handling', () {
    // Airplane mode, bad certificate, broken HTTP: all mean "no usable answer".
    final failures = <String, Object>{
      'no route (SocketException)': const SocketException('Network is unreachable'),
      'bad certificate (HandshakeException)': HandshakeException('bad certificate'),
      'broken HTTP (HttpException)': const HttpException('connection closed'),
      'client error': http.ClientException('failed'),
    };
    failures.forEach((name, error) {
      test('$name becomes the friendly offline message', () async {
        await expectLater(
          clientThrowing(error).get('/health'),
          throwsA(
            isA<ApiException>()
                .having((e) => e.status, 'status', 0)
                .having((e) => e.message, 'message', _offline),
          ),
        );
      });
    });
  });

  group('friendlyError', () {
    test('keeps an ApiException message', () {
      expect(friendlyError(const ApiException(409, 'sku already exists')), 'sku already exists');
    });

    test('never shows technical text', () {
      expect(friendlyError(Exception('pq: connection refused')), 'Something went wrong. Try again.');
      expect(friendlyError(StateError('Bad state: x')), 'Something went wrong. Try again.');
    });
  });

  group('release configuration', () {
    test('a release build must use https', () {
      expect(AppConfig.problemFor(baseUrl: 'http://10.0.2.2:8090', isRelease: true), isNotNull);
      expect(AppConfig.problemFor(baseUrl: '', isRelease: true), isNotNull);
      expect(AppConfig.problemFor(baseUrl: 'https://api.example.com', isRelease: true), isNull);
    });

    test('development may use plain http', () {
      expect(AppConfig.problemFor(baseUrl: 'http://10.0.2.2:8090', isRelease: false), isNull);
    });
  });
}
