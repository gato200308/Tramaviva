import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guru_app/screens/account_screen.dart';
import 'package:guru_app/services/api_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_support/secure_storage_mock.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    installSecureStorageMock({'session_token': List.filled(64, 'a').join()});
  });
  tearDown(removeSecureStorageMock);

  testWidgets('account shows pending and approved seller application states', (
    tester,
  ) async {
    var getCount = 0;
    final client = MockClient((request) async {
      if (request.method == 'GET') {
        getCount++;
        final application = switch (getCount) {
          1 => null,
          2 => {
            'id': 11,
            'status': 'pending',
            'workshop_name': 'Taller Las Palmas',
            'city': 'Tunja',
            'crafts': 'Tejidos',
          },
          _ => {
            'id': 11,
            'status': 'approved',
            'workshop_name': 'Taller Las Palmas',
            'city': 'Tunja',
            'crafts': 'Tejidos',
          },
        };
        return http.Response(
          jsonEncode({'success': true, 'solicitud': application}),
          200,
          headers: {'content-type': 'application/json'},
        );
      }

      final body = jsonDecode(request.body) as Map<String, dynamic>;
      expect(body['nombre_taller'], 'Taller Las Palmas');
      expect(body['ciudad'], 'Tunja');
      expect(body['artesanias'], 'Tejidos');
      return http.Response(
        jsonEncode({
          'success': true,
          'solicitud': {
            'id': 11,
            'status': 'pending',
            'workshop_name': body['nombre_taller'],
            'city': body['ciudad'],
            'crafts': body['artesanias'],
          },
        }),
        201,
        headers: {'content-type': 'application/json'},
      );
    });
    ApiClient.useClientForTesting(client);
    addTearDown(() {
      client.close();
      ApiClient.useClientForTesting(null);
    });

    await tester.pumpWidget(
      const MaterialApp(
        home: AccountScreen(
          nombre: 'Persona',
          correo: 'persona@tramaviva.local',
          direccion: '',
          telefono: '',
          rol: 'usuario',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Quiero vender'), findsOneWidget);
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'Taller Las Palmas',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'Tunja');
    await tester.enterText(find.byType(TextFormField).at(2), 'Tejidos');
    await tester.ensureVisible(find.text('Enviar solicitud'));
    await tester.tap(find.text('Enviar solicitud'));
    await tester.pumpAndSettle();

    expect(find.text('Solicitud en revisión'), findsOneWidget);
    expect(find.text('Enviar solicitud'), findsNothing);

    await tester.ensureVisible(find.text('Actualizar estado'));
    await tester.tap(find.text('Actualizar estado'));
    await tester.pumpAndSettle();

    expect(find.text('Solicitud aprobada'), findsOneWidget);
    expect(find.textContaining('inicia sesión de nuevo'), findsOneWidget);
  });
}
