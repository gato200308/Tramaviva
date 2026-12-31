import 'package:flutter/material.dart';
import 'dart:convert';
import '../services/api_client.dart';
import '../services/session_service.dart';

class EditProfileScreen extends StatefulWidget {
  final String nombre;
  final String correo;
  final String direccion;
  final String telefono;
  final String rol;

  const EditProfileScreen({
    super.key,
    required this.nombre,
    required this.correo,
    required this.direccion,
    required this.telefono,
    required this.rol,
  });

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController nombreController;
  late TextEditingController direccionController;
  late TextEditingController telefonoController;

  @override
  void initState() {
    super.initState();
    nombreController = TextEditingController(text: widget.nombre);
    direccionController = TextEditingController(text: widget.direccion);
    telefonoController = TextEditingController(text: widget.telefono);
  }

  @override
  void dispose() {
    nombreController.dispose();
    direccionController.dispose();
    telefonoController.dispose();
    super.dispose();
  }

  Future<void> guardarCambios() async {
    if (!_formKey.currentState!.validate()) return;

    try {
      final response = await ApiClient.postJson(
        '/auth/edit_profile.php',
        body: {
          'nombre': nombreController.text,
          'correo': widget.correo,
          'direccion': direccionController.text,
          'telefono': telefonoController.text,
        },
        authenticated: true,
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200 &&
          data is Map &&
          data['success'] == true &&
          data['user'] is Map) {
        await SessionService.saveUser(
          Map<String, dynamic>.from(data['user'] as Map),
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Perfil actualizado correctamente')),
        );
        Navigator.pop(context, true);
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              ApiClient.messageFor(
                response.statusCode,
                fallback: 'No se pudo actualizar el perfil.',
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
    return Scaffold(
      appBar: AppBar(title: const Text('Editar perfil')),
      resizeToAvoidBottomInset: true,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  TextFormField(
                    controller: nombreController,
                    decoration: const InputDecoration(labelText: 'Nombre'),
                    validator: (value) => value == null || value.isEmpty
                        ? 'Ingrese su nombre'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: direccionController,
                    decoration: const InputDecoration(labelText: 'Dirección'),
                    validator: (value) => value == null || value.isEmpty
                        ? 'Ingrese su dirección'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: telefonoController,
                    decoration: const InputDecoration(labelText: 'Teléfono'),
                    keyboardType: TextInputType.phone,
                    validator: (value) => value == null || value.isEmpty
                        ? 'Ingrese su teléfono'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    initialValue: widget.correo,
                    decoration: const InputDecoration(
                      labelText: 'Correo electrónico',
                    ),
                    enabled: false,
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: guardarCambios,
                    child: const Text('Guardar cambios'),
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
