// lib/services/product_service.dart
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/product.dart';

class ProductService {
  /// Obtiene la lista de productos desde la API.
  /// Ajusta la ruta si tu endpoint devuelve otra estructura.
  static Future<List<Product>> fetchProducts() async {
    final url = Uri.parse('${ApiConfig.baseUrl}/products/list.php');
    final resp = await http.get(url).timeout(ApiConfig.requestTimeout);

    if (resp.statusCode != 200) {
      throw Exception('Error al obtener productos: ${resp.statusCode}');
    }

    final body = json.decode(resp.body);

    // Soporta varios formatos comunes (array directo o envolturas con distintos nombres):
    // - lista directa: [ {...}, {...} ]
    // - envoltura: { "success": true, "data": [ ... ] }
    // - envoltura en español: { "success": true, "productos": [ ... ] }
  List? items;
    if (body is List) {
      items = body;
    } else if (body is Map) {
      if (body['data'] != null && body['data'] is List) {
        items = body['data'] as List;
      } else if (body['productos'] != null && body['productos'] is List) {
        items = body['productos'] as List;
      } else if (body['products'] != null && body['products'] is List) {
        items = body['products'] as List;
      }
    }

    if (items == null) {
      // Incluimos el body en el error para facilitar debugging remoto
      throw Exception('Formato inesperado desde la API de productos: ${resp.body}');
    }

  final products = items.map((e) {
      final map = Map<String, dynamic>.from(e as Map);
      final rawImage = (map['image'] ?? map['image_url'] ?? map['imagen'] ?? '').toString();
      String imageUrl = rawImage;
      // Si la API devuelve una URL absoluta que contiene '/uploads/' pero no '/uploads/products/'
      // la convertimos a la ruta con 'products' para apuntar al recurso correcto.
      if (imageUrl.isNotEmpty && imageUrl.startsWith(RegExp(r'https?://'))) {
        // Si la API ya devuelve una URL absoluta, la respetamos tal cual.
        // No forzamos cambios en su path porque el backend es quien decide dónde guarda archivos.
      } else if (imageUrl.isNotEmpty) {
        // Normalizar rutas relativas comunes sin alterar el subdirectorio 'uploads':
        // - solo nombre de archivo: "prod_xxx.jpg" -> "uploads/prod_xxx.jpg"
        // - "uploads/prod_xxx.jpg" -> "uploads/prod_xxx.jpg" (sin cambios)
        var cleaned = imageUrl.replaceAll(RegExp(r'^/+'), ''); // quitar slashes iniciales
        // si solo es un nombre de archivo (no contiene '/'), lo asumimos dentro de uploads
        if (!cleaned.contains('/')) {
          cleaned = 'uploads/$cleaned';
        }
        imageUrl = '${ApiConfig.baseUrl.replaceAll(RegExp(r'/+$'), '')}/${cleaned.replaceAll(RegExp(r'^/+'), '')}';
      }
      return Product(
        id: map['id']?.toString() ?? '',
        name: map['name']?.toString() ?? map['nombre']?.toString() ?? '',
        price: double.tryParse(map['price']?.toString() ?? '0') ?? 0.0,
        description: map['description']?.toString() ?? map['descripcion']?.toString() ?? '',
        imageUrl: imageUrl,
      );
    }).toList();

    return products;
  }
}