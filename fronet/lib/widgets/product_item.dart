import 'package:flutter/material.dart';
import '../models/product.dart';
import '../screens/product_detail_screen.dart';
import '../services/favorite_service.dart';
import '../config/app_theme.dart';
import '../utils/price_formatter.dart';

class ProductItem extends StatelessWidget {
  final Product product;
  final VoidCallback onAddToCart;

  const ProductItem({
    Key? key,
    required this.product,
    required this.onAddToCart,
  }) : super(key: key);

  void _openDetail(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (ctx) => ProductDetailScreen(product: product),
      ),
    );
  }

  Widget _buildImage() {
    final url = product.imageUrl;
    // Usa un asset de placeholder ya existente si no hay URL
    const placeholder = 'assets/logosinfondo.png';
    Widget placeholderWidget = ColoredBox(
      color: AppColors.cream,
      child: Center(
        child: Image.asset(
          placeholder,
          width: 40,
          height: 40,
          fit: BoxFit.contain,
        ),
      ),
    );

    try {
      if (url.isEmpty) return placeholderWidget;
      if (url.startsWith('http')) {
        return Image.network(
          url,
          width: 60,
          height: 60,
          fit: BoxFit.cover,
          frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
            if (wasSynchronouslyLoaded) return child;
            if (frame == null)
              return const SizedBox(
                width: 60,
                height: 60,
                child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
              );
            return child;
          },
          errorBuilder: (context, error, stackTrace) {
            return placeholderWidget;
          },
        );
      }
      return Image.asset(
        url,
        width: 60,
        height: 60,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => placeholderWidget,
      );
    } catch (_) {
      return placeholderWidget;
    }
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => _openDetail(context),
      child: Card(
        margin: const EdgeInsets.symmetric(vertical: 6),
        child: ListTile(
          leading: SizedBox(
            width: 64,
            height: 64,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: _buildImage(),
            ),
          ),
          title: Text(product.name),
          subtitle: Text(formatCop(product.price)),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Botón de favorito ❤️
              ValueListenableBuilder<List<Product>>(
                valueListenable: FavoriteService.favorites,
                builder: (context, favorites, _) {
                  final isFav = FavoriteService.isFavorite(product);
                  return IconButton(
                    icon: Icon(
                      isFav ? Icons.favorite : Icons.favorite_border,
                      color: isFav ? AppColors.terracotta : null,
                    ),
                    onPressed: () => FavoriteService.toggleFavorite(product),
                  );
                },
              ),
              // Botón de carrito 🛒
              IconButton(
                icon: const Icon(Icons.add_shopping_cart),
                onPressed: onAddToCart,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
