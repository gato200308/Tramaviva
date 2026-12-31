import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guru_app/screens/account_screen.dart';
import 'package:guru_app/screens/admin_seller_applications_screen.dart';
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

  testWidgets('only admin account offers the administrator panel', (
    tester,
  ) async {
    final client = MockClient((request) async {
      return http.Response(
        '{"success":true,"solicitud":null}',
        200,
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
    expect(find.text('Ver Historial'), findsOneWidget);
    expect(find.text('Panel de administrador'), findsNothing);

    await tester.pumpWidget(
      const MaterialApp(
        home: AccountScreen(
          nombre: 'Admin',
          correo: 'admin@tramaviva.local',
          direccion: '',
          telefono: '',
          rol: 'admin',
        ),
      ),
    );
    expect(find.text('Ver Historial'), findsOneWidget);
    expect(find.text('Panel de administrador'), findsOneWidget);
  });

  testWidgets('admin must confirm a rejection and provide a reason', (
    tester,
  ) async {
    var listRequests = 0;
    var reviewRequests = 0;
    final client = MockClient((request) async {
      if (request.method == 'GET') {
        listRequests++;
        final applications = listRequests == 1
            ? [
                {
                  'id': 5,
                  'applicant_name': 'Artesana',
                  'applicant_email': 'artesana@tramaviva.local',
                  'workshop_name': 'Taller Andino',
                  'city': 'Tunja',
                  'crafts': 'Tejidos',
                  'status': 'pending',
                },
              ]
            : [];
        return http.Response(
          jsonEncode({'success': true, 'solicitudes': applications}),
          200,
          headers: {'content-type': 'application/json'},
        );
      }

      reviewRequests++;
      expect(request.headers['authorization'], startsWith('Bearer '));
      expect(jsonDecode(request.body), {
        'id': 5,
        'accion': 'reject',
        'motivo': 'Faltan ejemplos.',
      });
      return http.Response(
        '{"success":true,"message":"Solicitud revisada."}',
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    ApiClient.useClientForTesting(client);
    addTearDown(() {
      client.close();
      ApiClient.useClientForTesting(null);
    });

    await tester.pumpWidget(
      const MaterialApp(home: AdminSellerApplicationsScreen()),
    );
    await tester.pumpAndSettle();
    expect(find.text('Taller Andino'), findsOneWidget);

    await tester.tap(find.text('Rechazar'));
    await tester.pumpAndSettle();
    expect(reviewRequests, 0);
    expect(find.text('Confirmar rechazo'), findsOneWidget);
    expect(
      tester
          .widget<ElevatedButton>(
            find.widgetWithText(ElevatedButton, 'Confirmar rechazo'),
          )
          .onPressed,
      isNull,
    );

    await tester.enterText(find.byType(TextField), 'Faltan ejemplos.');
    await tester.pump();
    expect(
      tester
          .widget<ElevatedButton>(
            find.widgetWithText(ElevatedButton, 'Confirmar rechazo'),
          )
          .onPressed,
      isNotNull,
    );
    await tester.tap(find.widgetWithText(ElevatedButton, 'Confirmar rechazo'));
    await tester.pumpAndSettle();

    expect(reviewRequests, 1);
    expect(find.text('No hay solicitudes de vendedor.'), findsOneWidget);
  });
}
