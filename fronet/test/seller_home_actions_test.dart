import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:guru_app/services/session_service.dart';
import 'package:guru_app/widgets/seller_home_actions.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('seller actions are restricted to seller accounts', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(home: const SellerHomeActions(role: 'usuario')),
    );
    expect(find.text('Publicar producto'), findsNothing);
    expect(find.text('Mis productos'), findsNothing);

    await tester.pumpWidget(
      MaterialApp(home: const SellerHomeActions(role: 'vendedor')),
    );
    expect(find.text('Publicar producto'), findsOneWidget);
    expect(find.text('Mis productos'), findsOneWidget);
  });

  testWidgets('seller role survives session storage and enables home actions', (
    tester,
  ) async {
    await SessionService.saveUser({
      'nombre': 'Taller, Wayuu: Artesanías',
      'rol': 'vendedor',
    });

    final user = await SessionService.getUser();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SellerHomeActions(role: user?['rol']?.toString() ?? ''),
        ),
      ),
    );

    expect(find.text('Publicar producto'), findsOneWidget);
    expect(find.text('Mis productos'), findsOneWidget);
    expect(user?['nombre'], 'Taller, Wayuu: Artesanías');
  });
}
