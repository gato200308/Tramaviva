import 'dart:convert';
import 'package:flutter/material.dart';
import '../services/api_client.dart';
import '../services/session_service.dart';
import '../config/app_theme.dart';
import '../utils/email_validator.dart';

const kBeige = AppColors.cream;
const kMarron = AppColors.terracotta;
const kAzul = AppColors.charcoal;
const kDorado = AppColors.terracotta;
const kTexto = AppColors.charcoal;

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
  late TextEditingController correoController;
  late TextEditingController direccionController;
  late TextEditingController telefonoController;

  @override
  void initState() {
    super.initState();
    nombreController = TextEditingController(text: widget.nombre);
    correoController = TextEditingController(text: widget.correo);
    direccionController = TextEditingController(text: widget.direccion);
    telefonoController = TextEditingController(text: widget.telefono);
  }

  @override
  void dispose() {
    nombreController.dispose();
    correoController.dispose();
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
          'correo': correoController.text,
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
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    const SizedBox(height: 24),
                    Text(
                      'Editar Perfil',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: kMarron,
                      ),
                    ),
                    const SizedBox(height: 24),
                    TextField(
                      controller: nombreController,
                      decoration: InputDecoration(
                        labelText: 'Nombre',
                        labelStyle: const TextStyle(color: kMarron),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: kMarron, width: 2),
                        ),
                        prefixIcon: const Icon(Icons.person, color: kMarron),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: correoController,
                      decoration: InputDecoration(
                        labelText: 'Correo electrónico',
                        labelStyle: const TextStyle(color: kMarron),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: kMarron, width: 2),
                        ),
                        prefixIcon: const Icon(Icons.email, color: kMarron),
                      ),
                      validator: (value) => isValidEmail(value)
                          ? null
                          : 'Ingrese un correo válido',
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: direccionController,
                      decoration: InputDecoration(
                        labelText: 'Dirección',
                        labelStyle: const TextStyle(color: kMarron),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: kMarron, width: 2),
                        ),
                        prefixIcon: const Icon(
                          Icons.location_on,
                          color: kMarron,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: telefonoController,
                      decoration: InputDecoration(
                        labelText: 'Teléfono',
                        labelStyle: const TextStyle(color: kMarron),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: kMarron, width: 2),
                        ),
                        prefixIcon: const Icon(Icons.phone, color: kMarron),
                      ),
                      keyboardType: TextInputType.phone,
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: guardarCambios,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: kAzul,
                        foregroundColor: AppColors.cream,
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Guardar cambios'),
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
