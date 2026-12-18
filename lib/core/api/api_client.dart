import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'api_exception.dart';

const _networkMessage =
    'Cannot reach the server. Check your connection and try again.';
const _serverMessage = 'The server had a problem. Try again in a moment.';

/// Small wrapper over `http`. Adds the headers, decodes JSON, and turns every
/// failure into an [ApiException]. Repositories are the only callers.
class ApiClient {
  ApiClient({
    required String baseUrl,
    required String? Function() token,
    required String? Function() organizationId,
    required void Function() onUnauthorized,
    http.Client? client,
    Duration timeout = const Duration(seconds: 20),
  }) : _baseUrl = baseUrl,
       _token = token,
       _organizationId = organizationId,
       _onUnauthorized = onUnauthorized,
       _http = client ?? http.Client(),
       _timeout = timeout;

  final String _baseUrl;
  final String? Function() _token;
  final String? Function() _organizationId;
  final void Function() _onUnauthorized;
  final http.Client _http;
  final Duration _timeout;

  // [handleUnauthorized] is false for sign-in, sign-up, sign-out and the
  // session check, where a 401 is an answer and not "your session ended".

  Future<dynamic> get(
    String path, {
    Map<String, String>? query,
    bool handleUnauthorized = true,
  }) => _send('GET', path, query: query, handle401: handleUnauthorized);

  Future<dynamic> post(
    String path,
    Object? body, {
    bool handleUnauthorized = true,
  }) => _send('POST', path, body: body, handle401: handleUnauthorized);

  Future<dynamic> put(String path, Object? body) =>
      _send('PUT', path, body: body, handle401: true);

  Future<dynamic> delete(String path) =>
      _send('DELETE', path, handle401: true);

  Future<dynamic> _send(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
    required bool handle401,
  }) async {
    final params = {...?query}..removeWhere((key, value) => value.isEmpty);
    final uri = Uri.parse(
      '$_baseUrl$path',
    ).replace(queryParameters: params.isEmpty ? null : params);

    final request = http.Request(method, uri);
    request.headers['Content-Type'] = 'application/json';
    final token = _token();
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    final organizationId = _organizationId();
    if (organizationId != null) {
      request.headers['X-Organization-ID'] = organizationId;
    }
    if (body != null) request.body = jsonEncode(body);

    final http.Response response;
    try {
      response = await _transmit(request).timeout(_timeout);
    } on TimeoutException {
      throw const ApiException(0, _networkMessage);
    } on IOException {
      // SocketException, TLS and HTTP errors: no usable answer from the server.
      throw const ApiException(0, _networkMessage);
    } on http.ClientException {
      throw const ApiException(0, _networkMessage);
    }
    return _decode(response, handle401);
  }

  Future<http.Response> _transmit(http.Request request) async {
    final streamed = await _http.send(request);
    return http.Response.fromStream(streamed);
  }

  dynamic _decode(http.Response response, bool handle401) {
    final status = response.statusCode;
    final text = utf8.decode(response.bodyBytes);

    if (status >= 200 && status < 300) {
      // DELETE answers 204 with an empty body: never jsonDecode that.
      if (status == 204 || text.trim().isEmpty) return null;
      try {
        return jsonDecode(text);
      } on FormatException {
        throw const ApiException(500, _serverMessage);
      }
    }
    if (status == 401 && handle401) _onUnauthorized();
    throw ApiException(status, _errorMessage(status, text));
  }

  String _errorMessage(int status, String text) {
    if (status >= 500) return _serverMessage;
    try {
      final json = jsonDecode(text);
      if (json is Map && json['error'] is String) return json['error'] as String;
    } on FormatException {
      // fall through to the generic text
    }
    if (status == 401) return 'Your session has ended. Sign in again.';
    if (status == 404) return 'Not found.';
    return 'The request failed ($status).';
  }
}
