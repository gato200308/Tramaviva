import 'package:flutter/material.dart';
import '../models/product.dart';
import '../utils/price_formatter.dart';

class CartItem extends StatelessWidget {
  final Product product;
  final VoidCallback onRemove;

  const CartItem({super.key, required this.product, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(product.name),
      subtitle: Text(formatCop(product.price)),
      trailing: IconButton(
        icon: const Icon(Icons.remove_circle),
        onPressed: onRemove,
      ),
    );
  }
}
