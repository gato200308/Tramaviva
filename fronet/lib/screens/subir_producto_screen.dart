import 'package:flutter/material.dart';
import 'dart:convert';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import '../services/api_client.dart';

class SubirProductoScreen extends StatefulWidget {
  const SubirProductoScreen({super.key});

  @override
  State<SubirProductoScreen> createState() => _SubirProductoScreenState();
}

class _SubirProductoScreenState extends State<SubirProductoScreen> {
  final nombreController = TextEditingController();
  final descripcionController = TextEditingController();
  final precioController = TextEditingController();
  final stockController = TextEditingController();
  String? imagenPath;

  Future<void> pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null && mounted) {
      setState(() {
        imagenPath = pickedFile.path;
      });
    }
  }

  Future<void> subirProducto() async {
    final fields = {
      'nombre': nombreController.text,
      'descripcion': descripcionController.text,
      'precio': precioController.text,
      'stock': stockController.text,
    };

    try {
      if (imagenPath != null && imagenPath!.isNotEmpty) {
        final image = await http.MultipartFile.fromPath('imagen', imagenPath!);
        final response = await ApiClient.postMultipart(
          '/products/add.php',
          fields: fields,
          files: [image],
          authenticated: true,
        );
        _handleResponse(response.statusCode, response.body);
      } else {
        final response = await ApiClient.postJson(
          '/products/add.php',
          body: fields,
          authenticated: true,
        );
        _handleResponse(response.statusCode, response.body);
      }
    } on ApiException catch (exception) {
      if (mounted && exception.statusCode != 401) {
        _showMessage(ApiClient.messageFor(exception.statusCode));
      }
    } catch (_) {
      if (mounted) _showMessage('No se pudo conectar con el servidor.');
    }
  }

  void _handleResponse(int statusCode, String body) {
    if (!mounted) return;
    if ((statusCode == 200 || statusCode == 201) && _isSuccess(body)) {
      _showMessage('Producto subido correctamente');
      Navigator.pop(context);
      return;
    }
    _showMessage(
      ApiClient.messageFor(
        statusCode,
        fallback: 'No se pudo subir el producto.',
        responseBody: body,
      ),
    );
  }

  bool _isSuccess(String body) {
    try {
      final payload = jsonDecode(body);
      return payload is Map && payload['success'] == true;
    } on FormatException {
      return false;
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Subir producto')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: ListView(
              children: [
                GestureDetector(
                  onTap: pickImage,
                  child: CircleAvatar(
                    radius: 40,
                    backgroundImage:
                        imagenPath != null && imagenPath!.isNotEmpty
                        ? FileImage(File(imagenPath!))
                        : null,
                    child: (imagenPath == null || imagenPath!.isEmpty)
                        ? const Icon(Icons.camera_alt, size: 40)
                        : null,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: nombreController,
                  decoration: const InputDecoration(labelText: 'Nombre'),
                ),
                TextField(
                  controller: descripcionController,
                  decoration: const InputDecoration(labelText: 'Descripción'),
                ),
                TextField(
                  controller: precioController,
                  decoration: const InputDecoration(labelText: 'Precio'),
                  keyboardType: TextInputType.number,
                ),
                TextField(
                  controller: stockController,
                  decoration: const InputDecoration(labelText: 'Inventario'),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: subirProducto,
                  child: const Text('Subir producto'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
