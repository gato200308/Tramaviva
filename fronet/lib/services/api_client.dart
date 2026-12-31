import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../utils/app_navigation.dart';
import 'session_service.dart';

class ApiException implements Exception {
  const ApiException(this.statusCode);

  final int statusCode;
}

class ApiClient {
  static bool _handlingUnauthorized = false;
  static http.Client? _testClient;

  static void useClientForTesting(http.Client? client) {
    _testClient = client;
  }

  static Future<http.Response> get(String path, {bool authenticated = false}) {
    final request = http.Request('GET', ApiConfig.uri(path));
    return _send(request, authenticated: authenticated);
  }

  static Future<http.Response> postJson(
    String path, {
    Map<String, dynamic> body = const {},
    bool authenticated = false,
  }) {
    final request = http.Request('POST', ApiConfig.uri(path))
      ..headers.addAll(ApiConfig.defaultHeaders)
      ..body = jsonEncode(body);
    return _send(request, authenticated: authenticated);
  }

  static Future<http.Response> postMultipart(
    String path, {
    required Map<String, String> fields,
    required List<http.MultipartFile> files,
    bool authenticated = false,
  }) {
    final request = http.MultipartRequest('POST', ApiConfig.uri(path))
      ..headers['Accept'] = 'application/json'
      ..fields.addAll(fields)
      ..files.addAll(files);
    return _send(request, authenticated: authenticated);
  }

  static Future<http.Response> _send(
    http.BaseRequest request, {
    required bool authenticated,
  }) async {
    if (authenticated) {
      final token = await SessionService.getToken();
      if (token == null || token.isEmpty) {
        await _expireSession();
        throw const ApiException(401);
      }
      request.headers['Authorization'] = 'Bearer $token';
    }

    request.headers['Accept'] = 'application/json';
    final client = _testClient;
    final sendRequest = client == null ? request.send() : client.send(request);
    final streamedResponse = await sendRequest.timeout(
      ApiConfig.requestTimeout,
    );
    final response = await http.Response.fromStream(
      streamedResponse,
    ).timeout(ApiConfig.requestTimeout);

    if (authenticated && response.statusCode == 401) {
      await _expireSession();
    }

    return response;
  }

  static Future<void> _expireSession() async {
    await SessionService.clearSession();
    if (_handlingUnauthorized) return;
    _handlingUnauthorized = true;
    appNavigatorKey.currentState?.pushNamedAndRemoveUntil(
      '/login',
      (route) => false,
    );
  }

  static void resetUnauthorizedHandling() {
    _handlingUnauthorized = false;
  }

  static String messageFor(
    int statusCode, {
    String fallback = 'No se pudo completar la solicitud.',
    String? responseBody,
  }) {
    switch (statusCode) {
      case 401:
        return 'Tu sesión venció o no es válida. Inicia sesión de nuevo.';
      case 403:
        return 'No tienes permisos para realizar esta acción.';
      case 429:
        return 'Demasiados intentos. Espera un momento y vuelve a intentarlo.';
    }

    if (responseBody != null && responseBody.isNotEmpty) {
      try {
        final payload = jsonDecode(responseBody);
        if (payload is Map && payload['message'] is String) {
          return payload['message'] as String;
        }
      } on FormatException {
        return fallback;
      }
    }

    return fallback;
  }
}
