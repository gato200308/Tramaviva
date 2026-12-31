import 'package:flutter/material.dart';

import '../config/app_theme.dart';
import '../models/product.dart';
import '../utils/price_formatter.dart';

class ProductDetailScreen extends StatelessWidget {
  const ProductDetailScreen({super.key, required this.product});

  final Product product;

  Widget _buildImage(String path, {required double height}) {
    if (path.startsWith('http')) {
      return Image.network(
        path,
        height: height,
        width: double.infinity,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) => _imagePlaceholder(height),
      );
    }
    if (path.isNotEmpty) {
      return Image.asset(
        path,
        height: height,
        width: double.infinity,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) => _imagePlaceholder(height),
      );
    }
    return _imagePlaceholder(height);
  }

  Widget _imagePlaceholder(double height) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: ColoredBox(
        color: AppColors.cream,
        child: Center(
          child: Image.asset(
            'assets/logosinfondo.png',
            height: 80,
            width: 80,
            fit: BoxFit.contain,
          ),
        ),
      ),
    );
  }

  Widget _details(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(product.name, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        Text(
          formatCop(product.price),
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        Text(
          product.description.isNotEmpty
              ? product.description
              : 'Este producto no tiene descripción aún.',
          style: const TextStyle(fontStyle: FontStyle.italic),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(product.name)),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final wideLayout = constraints.maxWidth >= 760;
          final image = ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Container(
              color: AppColors.cream,
              child: _buildImage(
                product.imageUrl,
                height: wideLayout ? 420 : 260,
              ),
            ),
          );

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1100),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: wideLayout
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: image),
                          const SizedBox(width: 32),
                          Expanded(child: _details(context)),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          image,
                          const SizedBox(height: 16),
                          _details(context),
                        ],
                      ),
              ),
            ),
          );
        },
      ),
    );
  }
}
