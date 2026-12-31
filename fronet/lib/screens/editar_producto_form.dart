import 'package:flutter/material.dart';
import 'dart:convert';
import '../config/api_config.dart';
import '../services/api_client.dart';

class EditarProductoForm extends StatefulWidget {
  final Map<String, dynamic> producto;
  const EditarProductoForm({Key? key, required this.producto})
    : super(key: key);

  @override
  State<EditarProductoForm> createState() => _EditarProductoFormState();
}

class _EditarProductoFormState extends State<EditarProductoForm> {
  late TextEditingController nombreController;
  late TextEditingController descripcionController;
  late TextEditingController precioController;
  late TextEditingController stockController;

  @override
  void initState() {
    super.initState();
    nombreController = TextEditingController(
      text: widget.producto['nombre'] ?? '',
    );
    descripcionController = TextEditingController(
      text: widget.producto['descripcion'] ?? '',
    );
    precioController = TextEditingController(
      text: widget.producto['precio']?.toString() ?? '',
    );
    stockController = TextEditingController(
      text: widget.producto['stock']?.toString() ?? '',
    );
  }

  @override
  void dispose() {
    nombreController.dispose();
    descripcionController.dispose();
    precioController.dispose();
    stockController.dispose();
    super.dispose();
  }

  Future<void> actualizarProducto() async {
    try {
      final response = await ApiClient.postJson(
        '/products/update.php',
        body: {
          'id': widget.producto['id'],
          'nombre': nombreController.text,
          'descripcion': descripcionController.text,
          'precio': double.tryParse(precioController.text) ?? 0,
          'stock': int.tryParse(stockController.text) ?? 0,
        },
        authenticated: true,
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200 &&
          data is Map &&
          data['success'] == true) {
        if (!mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Producto actualizado')));
        Navigator.pop(context, true);
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              ApiClient.messageFor(
                response.statusCode,
                fallback: 'No se pudo actualizar el producto.',
                responseBody: response.body,
              ),
            ),
          ),
        );
      }
    } on ApiException catch (exception) {
      if (mounted && exception.statusCode != 401) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(ApiClient.messageFor(exception.statusCode))),
        );
      }
    } on FormatException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('El servidor devolvió una respuesta inválida.'),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo conectar con el servidor.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final imagePath = widget.producto['imagen']?.toString() ?? '';
    final imagenUrl = imagePath.isEmpty
        ? null
        : imagePath.startsWith(RegExp(r'https?://'))
        ? imagePath
        : '${ApiConfig.baseUrl.replaceAll(RegExp(r'/+$'), '')}/${imagePath.replaceAll(RegExp(r'^/+'), '')}';

    return Scaffold(
      appBar: AppBar(title: Text('Editar producto')),
      resizeToAvoidBottomInset: true,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  imagenUrl != null
                      ? Image.network(
                          imagenUrl,
                          width: 80,
                          height: 80,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              Icon(Icons.image_not_supported, size: 80),
                        )
                      : Icon(Icons.image_not_supported, size: 80),
                  SizedBox(height: 16),
                  TextField(
                    controller: nombreController,
                    decoration: InputDecoration(labelText: 'Nombre'),
                  ),
                  TextField(
                    controller: descripcionController,
                    decoration: InputDecoration(labelText: 'Descripción'),
                  ),
                  TextField(
                    controller: precioController,
                    decoration: InputDecoration(labelText: 'Precio'),
                    keyboardType: TextInputType.number,
                  ),
                  TextField(
                    controller: stockController,
                    decoration: InputDecoration(labelText: 'Stock'),
                    keyboardType: TextInputType.number,
                  ),
                  SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: actualizarProducto,
                    child: Text('Guardar cambios'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
