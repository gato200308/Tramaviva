import 'package:flutter/material.dart';
import 'dart:io';
import 'dart:convert';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';

class SubirProductoScreen extends StatefulWidget {
  final int vendedorId;
  const SubirProductoScreen({super.key, required this.vendedorId});

  @override
  State<SubirProductoScreen> createState() => _SubirProductoScreenState();
}

class _SubirProductoScreenState extends State<SubirProductoScreen> {
  final nombreController = TextEditingController();
  final descripcionController = TextEditingController();
  final precioController = TextEditingController();
  final stockController = TextEditingController();
  String? imagenPath;
  String? imagenBase64;

  Future<void> pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() {
        imagenPath = pickedFile.path;
      });
      final bytes = await File(pickedFile.path).readAsBytes();
      imagenBase64 = base64Encode(bytes);
    }
  }

  Future<void> subirProducto() async {
    final url = '${ApiConfig.baseUrl}/products/add.php';
    final body = {
      'nombre': nombreController.text,
      'descripcion': descripcionController.text,
      'precio': precioController.text,
      'stock': stockController.text,
      'imagen_base64': imagenBase64 ?? '',
      'vendedor_id': widget.vendedorId.toString(),
    };

    try {
      http.Response response;

      // Si hay una imagen seleccionada como archivo, usar multipart upload
      if (imagenPath != null && imagenPath!.isNotEmpty) {
        final uri = Uri.parse(url);
        final req = http.MultipartRequest('POST', uri);
        // Añadir campos
        req.fields['nombre'] = nombreController.text;
        req.fields['descripcion'] = descripcionController.text;
        req.fields['precio'] = precioController.text;
        req.fields['stock'] = stockController.text;
        req.fields['vendedor_id'] = widget.vendedorId.toString();

        // Adjuntar archivo de imagen
        try {
          final multipartFile = await http.MultipartFile.fromPath('imagen', imagenPath!);
          req.files.add(multipartFile);
        } catch (e) {
          debugPrint('Error creando MultipartFile: $e');
        }

        // Enviar la petición
        final streamed = await req.send().timeout(ApiConfig.requestTimeout);
        response = await http.Response.fromStream(streamed);
      } else {
        // Sin archivo: enviar JSON con base64 (compatibilidad con el backend actual)
        final resp = await http.post(
          Uri.parse(url),
          headers: ApiConfig.defaultHeaders,
          body: jsonEncode(body),
        ).timeout(ApiConfig.requestTimeout);
        response = resp;
      }
      // Log de depuración (temporal): respuesta completa del servidor
  debugPrint('SubirProducto: status=${response.statusCode} body=${response.body}');

      if (response.statusCode == 200) {
        try {
          final resp = jsonDecode(response.body);
          if (resp['success'] == true) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Producto subido correctamente')),
            );
            Navigator.pop(context);
          } else {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text('Error: ${resp['message']}')));
          }
        } catch (e) {
          // El servidor no devolvió JSON válido (por ejemplo HTML con warnings/errores).
          debugPrint('SubirProducto: JSON parse error: $e');
          final truncated = response.body.length > 500 ? '${response.body.substring(0, 500)}...' : response.body;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Respuesta inesperada del servidor: $truncated')),
          );
        }
      } else {
        // Mostrar el body para depuración (puede ser HTML con errores del servidor)
        final truncated = response.body.length > 500 ? '${response.body.substring(0, 500)}...' : response.body;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error ${response.statusCode}: $truncated')));
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error de red: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Subir producto')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [
            GestureDetector(
              onTap: pickImage,
              child: CircleAvatar(
                radius: 40,
                backgroundImage: imagenPath != null && imagenPath!.isNotEmpty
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
    );
  }
}
