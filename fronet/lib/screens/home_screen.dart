import 'package:flutter/material.dart';
import '../models/product.dart';
import '../widgets/product_grid.dart';
import '../widgets/fake_button.dart';
import '../services/session_service.dart';
import 'account_screen.dart';
import '../services/cart_service.dart';
import '../services/product_service.dart';
import '../config/app_theme.dart';
import '../widgets/seller_home_actions.dart';
import 'cart_screen.dart';
import 'history_screen.dart';
import 'favorite_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cartSrv = CartService();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tramaviva'),
        actions: [
          IconButton(
            icon: const Icon(Icons.favorite, color: AppColors.cream),
            tooltip: 'Ver Favoritos',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const FavoriteScreen()),
              );
            },
          ),

          ValueListenableBuilder<int>(
            valueListenable: cartSrv.itemCount,
            builder: (context, count, _) {
              return Stack(
                alignment: Alignment.center,
                children: [
                  IconButton(
                    icon: const Icon(Icons.shopping_cart),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const CartScreen()),
                      );
                    },
                  ),
                  if (count > 0)
                    Positioned(
                      right: 8,
                      top: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.charcoal,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '$count',
                          style: const TextStyle(
                            color: AppColors.cream,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),

          IconButton(
            icon: const Icon(Icons.person, color: AppColors.cream),
            tooltip: 'Cuenta o Login',
            onPressed: () async {
              final user = await SessionService.getUser();
              if (!context.mounted) return;
              if (user != null) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AccountScreen(
                      nombre: user['nombre'] ?? '',
                      correo: user['correo'] ?? '',
                      direccion: user['direccion'] ?? '',
                      rol: user['rol'] ?? 'usuario',
                      telefono: user['telefono'] ?? '',
                    ),
                  ),
                );
              } else {
                Navigator.pushNamed(context, '/login');
              }
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            FutureBuilder<Map<String, dynamic>?>(
              future: SessionService.getUser(),
              builder: (context, snapshot) {
                return SellerHomeActions(
                  role: snapshot.data?['rol']?.toString() ?? '',
                );
              },
            ),
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                FakeButton(
                  text: 'Ir al Carrito',
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const CartScreen()),
                  ),
                ),
                FakeButton(
                  text: 'Ver Historial',
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const HistoryScreen()),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: FutureBuilder<List<Product>>(
                future: ProductService.fetchProducts(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('Error al cargar productos.'),
                          const SizedBox(height: 8),
                          ElevatedButton(
                            onPressed: () {
                              Navigator.pushReplacement(
                                context,
                                PageRouteBuilder(
                                  pageBuilder: (_, __, ___) =>
                                      const HomeScreen(),
                                  transitionDuration: Duration.zero,
                                ),
                              );
                            },
                            child: const Text('Reintentar'),
                          ),
                        ],
                      ),
                    );
                  }
                  final products = snapshot.data ?? [];
                  if (products.isEmpty) {
                    return const Center(
                      child: Text('No hay productos por el momento.'),
                    );
                  }
                  return ProductGrid(
                    products: products,
                    onAddToCart: cartSrv.add,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
