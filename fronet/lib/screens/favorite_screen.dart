import 'package:flutter/material.dart';
import '../models/product.dart';
import '../services/favorite_service.dart';
import '../widgets/product_grid.dart';
import '../services/cart_service.dart';

class FavoriteScreen extends StatelessWidget {
  const FavoriteScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cartSrv = CartService();

    return Scaffold(
      appBar: AppBar(title: const Text('Favoritos ❤️')),
      body: ValueListenableBuilder<List<Product>>(
        valueListenable: FavoriteService.favorites,
        builder: (context, favorites, _) {
          if (favorites.isEmpty) {
            return const Center(child: Text('No tienes favoritos aún.'));
          }
          return ProductGrid(products: favorites, onAddToCart: cartSrv.add);
        },
      ),
    );
  }
}
