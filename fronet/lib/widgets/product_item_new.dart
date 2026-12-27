import 'package:flutter/material.dart';
import '../models/product.dart';
import '../screens/product_detail_screen.dart';
import '../services/favorite_service.dart';

class ProductItemNew extends StatelessWidget {
  final Product product;
  final VoidCallback onAddToCart;

  const ProductItemNew({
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
    const placeholder = 'assets/logosinfondo.png';

    // Always render a fixed-size container to keep layout stable.
    Widget placeholderWidget = Image.asset(
      placeholder,
      width: 60,
      height: 60,
      fit: BoxFit.cover,
    );

    try {
      if (url.isEmpty) {
        return placeholderWidget;
      }

      if (url.startsWith('http')) {
        // Use Image.network with errorBuilder to avoid throwing and to show placeholder
        return Image.network(
          url,
          width: 60,
          height: 60,
          fit: BoxFit.cover,
          frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
            if (wasSynchronouslyLoaded) return child;
            if (frame == null) {
              return const SizedBox(width: 60, height: 60, child: Center(child: CircularProgressIndicator(strokeWidth: 2)));
            }
            return child;
          },
          errorBuilder: (context, error, stackTrace) {
            // Log if needed but don't show raw error in UI
            // debugPrint('Image load error: $error');
            return placeholderWidget;
          },
        );
      }

      // If it's a local asset path, try to load it, fallback to placeholder on error
      return Image.asset(url, width: 60, height: 60, fit: BoxFit.cover);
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
          subtitle: Text('\$${product.price.toStringAsFixed(2)}'),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ValueListenableBuilder<List<Product>>(
                valueListenable: FavoriteService.favorites,
                builder: (context, favorites, _) {
                  final isFav = FavoriteService.isFavorite(product);
                  return IconButton(
                    icon: Icon(
                      isFav ? Icons.favorite : Icons.favorite_border,
                      color: isFav ? Colors.red : null,
                    ),
                    onPressed: () => FavoriteService.toggleFavorite(product),
                  );
                },
              ),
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
