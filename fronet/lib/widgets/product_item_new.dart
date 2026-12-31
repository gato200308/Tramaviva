import 'package:flutter/material.dart';

import '../models/product.dart';
import '../screens/product_detail_screen.dart';
import '../services/favorite_service.dart';
import '../config/app_theme.dart';
import '../utils/price_formatter.dart';

class ProductItemNew extends StatelessWidget {
  const ProductItemNew({
    super.key,
    required this.product,
    required this.onAddToCart,
    this.compact = false,
  });

  final Product product;
  final VoidCallback onAddToCart;
  final bool compact;

  void _openDetail(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => ProductDetailScreen(product: product),
      ),
    );
  }

  Widget _imagePlaceholder(double width, double height) {
    return SizedBox(
      width: width,
      height: height,
      child: ColoredBox(
        color: AppColors.cream,
        child: Center(
          child: Image.asset(
            'assets/logosinfondo.png',
            width: width < 80 ? 40 : 64,
            height: height < 80 ? 40 : 64,
            fit: BoxFit.contain,
          ),
        ),
      ),
    );
  }

  Widget _buildImage(double width, double height) {
    if (product.imageUrl.isEmpty) {
      return _imagePlaceholder(width, height);
    }
    if (product.imageUrl.startsWith('http')) {
      return Image.network(
        product.imageUrl,
        width: width,
        height: height,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) =>
            _imagePlaceholder(width, height),
      );
    }
    return Image.asset(
      product.imageUrl,
      width: width,
      height: height,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) =>
          _imagePlaceholder(width, height),
    );
  }

  Widget _actions() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ValueListenableBuilder<List<Product>>(
          valueListenable: FavoriteService.favorites,
          builder: (context, favorites, _) {
            final isFavorite = FavoriteService.isFavorite(product);
            return IconButton(
              tooltip: isFavorite
                  ? 'Quitar de favoritos'
                  : 'Agregar a favoritos',
              icon: Icon(
                isFavorite ? Icons.favorite : Icons.favorite_border,
                color: isFavorite ? AppColors.terracotta : null,
              ),
              onPressed: () => FavoriteService.toggleFavorite(product),
            );
          },
        ),
        IconButton(
          tooltip: 'Agregar al carrito',
          icon: const Icon(Icons.add_shopping_cart),
          onPressed: onAddToCart,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return Card(
        margin: const EdgeInsets.all(4),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _openDetail(context),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: _buildImage(80, 88),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              formatCop(product.price),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          _actions(),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Card(
      margin: const EdgeInsets.all(4),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openDetail(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(height: 100, child: _buildImage(double.infinity, 100)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          formatCop(product.price),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      _actions(),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
