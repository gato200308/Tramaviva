import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guru_app/screens/edit_profile_screen.dart';
import 'package:guru_app/screens/register.dart';
import 'package:guru_app/services/api_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_support/secure_storage_mock.dart';

void main() {
  testWidgets('registration accepts workshop email with a long local TLD', (
    tester,
  ) async {
    final client = MockClient((request) async {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      expect(body['correo'], 'nuevo@tramaviva.local');
      return http.Response(
        jsonEncode({'success': true}),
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
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (context) => const RegisterScreen(),
                ),
              ),
              child: const Text('Abrir registro'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir registro'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Nuevo taller');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'nuevo@tramaviva.local',
    );
    await tester.enterText(
      find.byType(TextFormField).at(2),
      'clave-de-prueba-2026',
    );
    await tester.enterText(
      find.byType(TextFormField).at(3),
      'clave-de-prueba-2026',
    );
    final registerButton = find.widgetWithText(ElevatedButton, 'Crear Cuenta');
    await tester.ensureVisible(registerButton);
    await tester.tap(registerButton);
    await tester.pumpAndSettle();

    expect(find.text('Por favor ingresa un correo válido'), findsNothing);
    expect(find.text('Abrir registro'), findsOneWidget);
  });

  testWidgets('profile accepts workshop email with a local TLD', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    installSecureStorageMock({'session_token': List.filled(64, 'a').join()});
    addTearDown(removeSecureStorageMock);

    final client = MockClient((request) async {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      expect(body['correo'], 'taller@tramaviva.local');
      return http.Response(
        jsonEncode({
          'success': true,
          'user': {
            'id': 5,
            'nombre': 'Taller',
            'correo': body['correo'],
            'rol': 'usuario',
            'direccion': '',
            'telefono': '',
          },
        }),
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
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (context) => const EditProfileScreen(
                    nombre: 'Taller',
                    correo: 'persona@tramaviva.local',
                    direccion: '',
                    telefono: '',
                    rol: 'usuario',
                  ),
                ),
              ),
              child: const Text('Abrir perfil'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir perfil'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).first,
      'taller@tramaviva.local',
    );
    await tester.ensureVisible(find.text('Guardar cambios'));
    await tester.tap(find.text('Guardar cambios'));
    await tester.pumpAndSettle();

    expect(find.text('Ingrese un correo válido'), findsNothing);
    expect(find.text('Abrir perfil'), findsOneWidget);
  });
}
