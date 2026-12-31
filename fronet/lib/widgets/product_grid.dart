import 'package:flutter/material.dart';

import '../models/product.dart';
import 'product_item_new.dart';

class ProductGrid extends StatelessWidget {
  const ProductGrid({
    super.key,
    required this.products,
    required this.onAddToCart,
  });

  final List<Product> products;
  final void Function(Product product) onAddToCart;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1150
            ? 3
            : constraints.maxWidth >= 760
            ? 2
            : 1;
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200),
            child: GridView.builder(
              padding: const EdgeInsets.all(8),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                mainAxisExtent: columns == 1 ? 112 : 220,
              ),
              itemCount: products.length,
              itemBuilder: (context, index) {
                final product = products[index];
                return ProductItemNew(
                  product: product,
                  compact: columns == 1,
                  onAddToCart: () => onAddToCart(product),
                );
              },
            ),
          ),
        );
      },
    );
  }
}
