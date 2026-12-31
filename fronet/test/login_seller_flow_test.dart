import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guru_app/main.dart';
import 'package:guru_app/services/api_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_support/secure_storage_mock.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    installSecureStorageMock();
  });
  tearDown(removeSecureStorageMock);

  testWidgets('taller local email logs in and reveals seller actions', (
    tester,
  ) async {
    final client = MockClient((request) async {
      if (request.url.path == '/auth/login.php') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['correo'], 'taller@tramaviva.local');
        expect(body['contrasena'], 'tramaviva-demo-2026');
        return http.Response(
          jsonEncode({
            'success': true,
            'token': 'test-session-token',
            'user': {
              'id': 7,
              'nombre': 'Taller de prueba',
              'correo': 'taller@tramaviva.local',
              'rol': 'vendedor',
            },
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }

      if (request.url.path == '/products/list.php') {
        return http.Response(
          jsonEncode({'success': true, 'productos': []}),
          200,
          headers: {'content-type': 'application/json'},
        );
      }

      fail('Unexpected request: ${request.method} ${request.url.path}');
    });
    ApiClient.useClientForTesting(client);
    addTearDown(() {
      client.close();
      ApiClient.useClientForTesting(null);
    });

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Cuenta o Login'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'taller@tramaviva.local',
    );
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'tramaviva-demo-2026',
    );
    await tester.tap(find.text('Iniciar Sesión'));
    await tester.pumpAndSettle();

    expect(find.text('Publicar producto'), findsOneWidget);
    expect(find.text('Mis productos'), findsOneWidget);
    expect(find.text('Por favor ingresa un correo válido'), findsNothing);
  });
}
