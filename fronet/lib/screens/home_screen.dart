import 'package:flutter/material.dart';
import '../models/product.dart';
import '../widgets/product_item_new.dart';
import '../widgets/fake_button.dart';
import '../services/session_service.dart';
import 'account_screen.dart';
import '../services/cart_service.dart';
import '../services/product_service.dart';
import 'cart_screen.dart';
import 'history_screen.dart';
import 'favorite_screen.dart'; // 👈 Importamos la nueva pantalla

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cartSrv = CartService();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Guru Store'),
        actions: [
          // ❤️ Botón de favoritos
          IconButton(
            icon: const Icon(Icons.favorite, color: Colors.red),
            tooltip: 'Ver Favoritos',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const FavoriteScreen()),
              );
            },
          ),

          // 🛒 Botón de carrito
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
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '$count',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),

          // 👤 Botón de cuenta
          IconButton(
            icon: const Icon(Icons.person, color: Color(0xFF8B4513)),
            tooltip: 'Cuenta o Login',
            onPressed: () async {
              final user = await SessionService.getUser();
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
                      id: user['id'] ?? '',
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
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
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
                          Text('Error al cargar productos: ${snapshot.error}'),
                          const SizedBox(height: 8),
                          ElevatedButton(
                            onPressed: () {
                              Navigator.pushReplacement(
                                context,
                                PageRouteBuilder(
                                  pageBuilder: (_, __, ___) => const HomeScreen(),
                                  transitionDuration: Duration.zero,
                                ),
                              );
                            },
                            child: const Text('Reintentar'),
                          )
                        ],
                      ),
                    );
                  }
                  final products = snapshot.data ?? [];
                  if (products.isEmpty) {
                    return const Center(child: Text('No hay productos por el momento.'));
                  }
                  return ListView.builder(
                    itemCount: products.length,
                    itemBuilder: (ctx, i) {
                      final p = products[i];
                      return ProductItemNew(product: p, onAddToCart: () => cartSrv.add(p));
                    },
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
