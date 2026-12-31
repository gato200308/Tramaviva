import 'dart:convert';

import 'package:flutter/material.dart';

import '../services/api_client.dart';

class SellerApplicationPanel extends StatefulWidget {
  const SellerApplicationPanel({super.key});

  @override
  State<SellerApplicationPanel> createState() => _SellerApplicationPanelState();
}

class _SellerApplicationPanelState extends State<SellerApplicationPanel> {
  final _formKey = GlobalKey<FormState>();
  final _workshopController = TextEditingController();
  final _cityController = TextEditingController();
  final _craftsController = TextEditingController();
  late Future<Map<String, dynamic>?> _application;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _application = _loadApplication();
  }

  @override
  void dispose() {
    _workshopController.dispose();
    _cityController.dispose();
    _craftsController.dispose();
    super.dispose();
  }

  Future<Map<String, dynamic>?> _loadApplication() async {
    final response = await ApiClient.get(
      '/auth/seller_application.php',
      authenticated: true,
    );
    final data = jsonDecode(response.body);
    if (response.statusCode != 200 || data is! Map || data['success'] != true) {
      throw ApiException(response.statusCode);
    }

    final application = data['solicitud'];
    if (application == null) return null;
    if (application is Map) return Map<String, dynamic>.from(application);
    throw const FormatException('La respuesta de la solicitud no es válida.');
  }

  Future<void> _refreshApplication() async {
    setState(() {
      _application = _loadApplication();
    });
  }

  Future<void> _submitApplication() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);
    try {
      final response = await ApiClient.postJson(
        '/auth/seller_application.php',
        authenticated: true,
        body: {
          'nombre_taller': _workshopController.text.trim(),
          'ciudad': _cityController.text.trim(),
          'artesanias': _craftsController.text.trim(),
        },
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 201 &&
          data is Map &&
          data['success'] == true) {
        await _refreshApplication();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Solicitud enviada para revisión.')),
          );
        }
      } else if (mounted) {
        if (response.statusCode == 409) {
          await _refreshApplication();
        }
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              ApiClient.messageFor(
                response.statusCode,
                fallback: 'No se pudo enviar la solicitud.',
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
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Widget _statusCard({
    required String title,
    required String message,
    required Color color,
    Widget? action,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                color: color,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(message),
            if (action != null) ...[const SizedBox(height: 8), action],
          ],
        ),
      ),
    );
  }

  Widget _requestForm({String? rejectionNote}) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Quiero vender',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'Envíanos los datos de tu taller para que un administrador revise la solicitud.',
              ),
              if (rejectionNote != null && rejectionNote.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text('Motivo del rechazo: $rejectionNote'),
              ],
              const SizedBox(height: 12),
              TextFormField(
                controller: _workshopController,
                maxLength: 100,
                decoration: const InputDecoration(
                  labelText: 'Nombre del taller',
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Ingresa el nombre del taller'
                    : null,
              ),
              TextFormField(
                controller: _cityController,
                maxLength: 100,
                decoration: const InputDecoration(labelText: 'Ciudad'),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Ingresa la ciudad'
                    : null,
              ),
              TextFormField(
                controller: _craftsController,
                maxLength: 3000,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: '¿Qué artesanías haces?',
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Cuéntanos qué artesanías haces'
                    : null,
              ),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: _isSubmitting ? null : _submitApplication,
                child: _isSubmitting
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Enviar solicitud'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>?>(
      future: _application,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          final error = snapshot.error;
          final message = error is ApiException
              ? ApiClient.messageFor(error.statusCode)
              : 'No se pudo consultar tu solicitud.';
          return _statusCard(
            title: 'Quiero vender',
            message: message,
            color: Theme.of(context).colorScheme.error,
            action: TextButton(
              onPressed: _refreshApplication,
              child: const Text('Reintentar'),
            ),
          );
        }
        if (!snapshot.hasData &&
            snapshot.connectionState == ConnectionState.waiting) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Center(child: CircularProgressIndicator()),
            ),
          );
        }

        final application = snapshot.data;
        if (application == null) return _requestForm();

        switch (application['status']) {
          case 'pending':
            return _statusCard(
              title: 'Solicitud en revisión',
              message: 'Un administrador revisará los datos de tu taller.',
              color: Theme.of(context).colorScheme.primary,
              action: TextButton.icon(
                onPressed: _refreshApplication,
                icon: const Icon(Icons.refresh),
                label: const Text('Actualizar estado'),
              ),
            );
          case 'approved':
            return _statusCard(
              title: 'Solicitud aprobada',
              message:
                  'Cierra sesión e inicia sesión de nuevo para activar las opciones de vendedor.',
              color: Colors.green.shade800,
            );
          case 'rejected':
            return _requestForm(
              rejectionNote: application['review_note']?.toString(),
            );
          default:
            return _statusCard(
              title: 'Solicitud no disponible',
              message: 'No reconocemos el estado de tu solicitud.',
              color: Theme.of(context).colorScheme.error,
              action: TextButton(
                onPressed: _refreshApplication,
                child: const Text('Actualizar'),
              ),
            );
        }
      },
    );
  }
}
