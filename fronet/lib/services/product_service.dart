import 'dart:convert';

import '../config/api_config.dart';
import '../models/product.dart';
import 'api_client.dart';

class ProductService {
  static Future<List<Product>> fetchProducts() async {
    final response = await ApiClient.get('/products/list.php');

    if (response.statusCode != 200) {
      throw Exception('No se pudieron cargar los productos.');
    }

    final payload = jsonDecode(response.body);
    if (payload is! Map || payload['success'] != true) {
      throw Exception('No se pudieron cargar los productos.');
    }

    final items = payload['productos'];
    if (items is! List) {
      throw const FormatException('La respuesta de productos no es válida.');
    }

    return items
        .map((item) {
          if (item is! Map) {
            throw const FormatException(
              'La respuesta de productos no es válida.',
            );
          }
          final map = Map<String, dynamic>.from(item);
          final rawImage = (map['imagen'] ?? '').toString();
          var imageUrl = rawImage;

          if (imageUrl.isNotEmpty &&
              !imageUrl.startsWith(RegExp(r'https?://'))) {
            var cleaned = imageUrl.replaceAll(RegExp(r'^/+'), '');
            if (!cleaned.contains('/')) {
              cleaned = 'uploads/$cleaned';
            }
            imageUrl =
                '${ApiConfig.baseUrl.replaceAll(RegExp(r'/+$'), '')}/$cleaned';
          }

          return Product(
            id: map['id']?.toString() ?? '',
            name: map['nombre']?.toString() ?? '',
            price: double.tryParse((map['precio'] ?? '').toString()) ?? 0,
            description: map['descripcion']?.toString() ?? '',
            imageUrl: imageUrl,
          );
        })
        .toList(growable: false);
  }
}
