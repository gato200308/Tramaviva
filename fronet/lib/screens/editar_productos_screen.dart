import 'package:flutter/material.dart';
import 'dart:convert';
import '../config/api_config.dart';
import '../services/api_client.dart';
import 'editar_producto_form.dart';
import '../utils/price_formatter.dart';

class EditarProductosScreen extends StatefulWidget {
  const EditarProductosScreen({super.key});

  @override
  State<EditarProductosScreen> createState() => _EditarProductosScreenState();
}

class _EditarProductosScreenState extends State<EditarProductosScreen> {
  Future<List<dynamic>> cargarProductos() async {
    final response = await ApiClient.get(
      '/products/list_by_vendedor.php',
      authenticated: true,
    );
    final data = jsonDecode(response.body);
    if (response.statusCode == 200 &&
        data is Map &&
        data['success'] == true &&
        data['productos'] is List) {
      return data['productos'] as List<dynamic>;
    } else {
      throw ApiException(response.statusCode);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Editar productos')),
      body: SafeArea(
        child: FutureBuilder<List<dynamic>>(
          future: cargarProductos(),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              if (snapshot.hasError) {
                final error = snapshot.error;
                final message = error is ApiException
                    ? ApiClient.messageFor(error.statusCode)
                    : 'No se pudieron cargar tus productos.';
                return Center(child: Text(message));
              }
              return const Center(child: CircularProgressIndicator());
            }
            final productos = snapshot.data!;
            if (productos.isEmpty) {
              return const Center(child: Text('No tienes productos subidos.'));
            }
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1000),
                child: ListView.builder(
                  itemCount: productos.length,
                  itemBuilder: (context, index) {
                    final producto = productos[index];
                    final rawImage = (producto['imagen'] ?? '').toString();
                    final rawPrice = producto['precio'];
                    final price = rawPrice is num
                        ? rawPrice
                        : num.tryParse(rawPrice?.toString() ?? '');
                    String? imagenUrl;
                    if (rawImage.isNotEmpty) {
                      if (rawImage.startsWith(RegExp(r'https?://'))) {
                        // URL absoluta desde la API: la usamos tal cual.
                        imagenUrl = rawImage;
                      } else {
                        // Rutas relativas: si la API solo devuelve el nombre del archivo, asumimos 'uploads/<archivo>'
                        var cleaned = rawImage.replaceAll(RegExp(r'^/+'), '');
                        if (!cleaned.contains('/')) {
                          cleaned = 'uploads/$cleaned';
                        }
                        imagenUrl =
                            '${ApiConfig.baseUrl.replaceAll(RegExp(r'/+$'), '')}/${cleaned.replaceAll(RegExp(r'^/+'), '')}';
                      }
                    }

                    return Card(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      child: ListTile(
                        leading: SizedBox(
                          width: 80,
                          height: 80,
                          child: imagenUrl != null
                              ? Image.network(
                                  imagenUrl,
                                  width: 80,
                                  height: 80,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) =>
                                      const Icon(
                                        Icons.image_not_supported,
                                        size: 80,
                                      ),
                                )
                              : const Icon(Icons.image_not_supported, size: 80),
                        ),
                        title: Text(producto['nombre']),
                        subtitle: Text(
                          price == null
                              ? 'Precio no disponible'
                              : 'Precio: ${formatCop(price)}',
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit),
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        EditarProductoForm(producto: producto),
                                  ),
                                ).then((_) => setState(() {}));
                              },
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete),
                              onPressed: () async {
                                try {
                                  final response = await ApiClient.postJson(
                                    '/products/delete.php',
                                    body: {'id': producto['id']},
                                    authenticated: true,
                                  );
                                  final data = jsonDecode(response.body);
                                  if (response.statusCode == 200 &&
                                      data is Map &&
                                      data['success'] == true) {
                                    if (!context.mounted) return;
                                    setState(() {});
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Producto eliminado'),
                                      ),
                                    );
                                  } else if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          ApiClient.messageFor(
                                            response.statusCode,
                                            fallback:
                                                'No se pudo eliminar el producto.',
                                            responseBody: response.body,
                                          ),
                                        ),
                                      ),
                                    );
                                  }
                                } on ApiException catch (exception) {
                                  if (context.mounted &&
                                      exception.statusCode != 401) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          ApiClient.messageFor(
                                            exception.statusCode,
                                          ),
                                        ),
                                      ),
                                    );
                                  }
                                } catch (_) {
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'No se pudo conectar con el servidor.',
                                        ),
                                      ),
                                    );
                                  }
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
