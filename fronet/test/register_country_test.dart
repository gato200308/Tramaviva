import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guru_app/screens/register.dart';

void main() {
  testWidgets('registration starts with Colombia country code', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: RegisterScreen()));
    await tester.pumpAndSettle();

    expect(find.textContaining('+57'), findsOneWidget);
  });
}
