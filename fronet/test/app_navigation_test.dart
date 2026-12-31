import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guru_app/screens/login.dart';
import 'package:guru_app/utils/app_navigation.dart';

void main() {
  testWidgets('returning to catalog clears the login route from navigation', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          appBar: AppBar(title: const Text('Catálogo')),
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (context) => const LoginScreen(),
                ),
              ),
              child: const Text('Abrir login'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir login'));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Volver al catálogo'), findsOneWidget);
    expect(find.text('¿Olvidaste tu contraseña?'), findsNothing);

    await tester.tap(find.byTooltip('Volver al catálogo'));
    await tester.pumpAndSettle();

    expect(find.text('Catálogo'), findsOneWidget);
    expect(find.byTooltip('Back'), findsNothing);
  });

  testWidgets('successful login leaves no back arrow on the catalog', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          appBar: AppBar(title: const Text('Catálogo')),
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (context) => Scaffold(
                    appBar: AppBar(title: const Text('Login')),
                    body: Center(
                      child: Builder(
                        builder: (context) => ElevatedButton(
                          onPressed: () => navigateToCatalog(context),
                          child: const Text('Login exitoso'),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              child: const Text('Abrir login'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Abrir login'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Login exitoso'));
    await tester.pumpAndSettle();

    expect(find.text('Catálogo'), findsOneWidget);
    expect(find.byTooltip('Back'), findsNothing);
  });
}
