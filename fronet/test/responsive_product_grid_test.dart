import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guru_app/models/product.dart';
import 'package:guru_app/screens/home_screen.dart';
import 'package:guru_app/widgets/product_grid.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('product grid fits phone, tablet, and desktop widths', (
    tester,
  ) async {
    final view = tester.view;
    addTearDown(view.resetPhysicalSize);
    addTearDown(view.resetDevicePixelRatio);

    final products = List.generate(
      6,
      (index) => Product(
        id: '$index',
        name: 'Producto artesanal $index',
        price: 12000,
        description: 'Descripción de prueba',
        imageUrl: '',
      ),
    );

    for (final size in [
      const Size(360, 800),
      const Size(390, 844),
      const Size(768, 1024),
      const Size(800, 900),
      const Size(1280, 900),
    ]) {
      view.physicalSize = size;
      view.devicePixelRatio = 1;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ProductGrid(products: products, onAddToCart: (_) {}),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('home account action remains inside phone, tablet, and desktop', (
    tester,
  ) async {
    final view = tester.view;
    addTearDown(view.resetPhysicalSize);
    addTearDown(view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});

    for (final size in [
      const Size(320, 720),
      const Size(360, 800),
      const Size(768, 1024),
      const Size(1280, 900),
    ]) {
      view.physicalSize = size;
      view.devicePixelRatio = 1;
      await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
      final accountAction = tester.getRect(find.byTooltip('Cuenta o Login'));

      expect(accountAction.right, lessThanOrEqualTo(size.width));
      expect(tester.takeException(), isNull);
    }
  });
}
