import 'dart:convert';

import 'package:flutter/material.dart';

import '../services/api_client.dart';

class AdminSellerApplicationsScreen extends StatefulWidget {
  const AdminSellerApplicationsScreen({super.key});

  @override
  State<AdminSellerApplicationsScreen> createState() =>
      _AdminSellerApplicationsScreenState();
}

class _AdminSellerApplicationsScreenState
    extends State<AdminSellerApplicationsScreen> {
  late Future<List<Map<String, dynamic>>> _applications;
  bool _isReviewing = false;

  @override
  void initState() {
    super.initState();
    _applications = _loadApplications();
  }

  Future<List<Map<String, dynamic>>> _loadApplications() async {
    final response = await ApiClient.get(
      '/auth/admin_seller_applications.php',
      authenticated: true,
    );
    final data = jsonDecode(response.body);
    if (response.statusCode != 200 || data is! Map || data['success'] != true) {
      throw ApiException(response.statusCode);
    }
    final applications = data['solicitudes'];
    if (applications is! List) {
      throw const FormatException('La lista de solicitudes no es válida.');
    }
    return applications
        .whereType<Map>()
        .map((application) => Map<String, dynamic>.from(application))
        .toList();
  }

  Future<void> _refresh() async {
    final applications = _loadApplications();
    setState(() {
      _applications = applications;
    });
    await applications;
  }

  Future<void> _review(Map<String, dynamic> application, String action) async {
    final reason = await _confirmReview(application, action);
    if (reason == null || !mounted) return;

    setState(() => _isReviewing = true);
    try {
      final response = await ApiClient.postJson(
        '/auth/admin_seller_applications.php',
        authenticated: true,
        body: {'id': application['id'], 'accion': action, 'motivo': reason},
      );
      final data = jsonDecode(response.body);
      if (response.statusCode != 200 ||
          data is! Map ||
          data['success'] != true) {
        throw ApiException(response.statusCode);
      }
      await _refresh();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              action == 'approve'
                  ? 'Solicitud aprobada.'
                  : 'Solicitud rechazada.',
            ),
          ),
        );
      }
    } on ApiException catch (exception) {
      if (mounted) {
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
    } catch (exception) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo conectar con el servidor.')),
        );
      }
      debugPrint(
        'admin_seller_application_request_failed: ${exception.runtimeType}',
      );
    } finally {
      if (mounted) setState(() => _isReviewing = false);
    }
  }

  Future<String?> _confirmReview(
    Map<String, dynamic> application,
    String action,
  ) async {
    return showDialog<String>(
      context: context,
      builder: (_) => _ReviewConfirmationDialog(
        action: action,
        applicantName: application['applicant_name']?.toString() ?? '',
      ),
    );
  }

  Widget _applicationCard(Map<String, dynamic> application) {
    final isPending = application['status'] == 'pending';
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              application['workshop_name']?.toString() ?? 'Taller',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Text('Solicitante: ${application['applicant_name'] ?? ''}'),
            Text('Correo: ${application['applicant_email'] ?? ''}'),
            Text('Ciudad: ${application['city'] ?? ''}'),
            Text('Artesanías: ${application['crafts'] ?? ''}'),
            Text('Estado: ${application['status'] ?? ''}'),
            if (application['review_note'] != null)
              Text('Motivo: ${application['review_note']}'),
            if (application['reviewer_name'] != null)
              Text(
                'Revisó: ${application['reviewer_name']} · '
                '${application['reviewed_at'] ?? ''}',
              ),
            if (isPending) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  OutlinedButton(
                    onPressed: _isReviewing
                        ? null
                        : () => _review(application, 'approve'),
                    child: const Text('Aprobar'),
                  ),
                  OutlinedButton(
                    onPressed: _isReviewing
                        ? null
                        : () => _review(application, 'reject'),
                    child: const Text('Rechazar'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Panel de administrador')),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _applications,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            final error = snapshot.error;
            final message = error is ApiException
                ? ApiClient.messageFor(error.statusCode)
                : 'No se pudieron cargar las solicitudes.';
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(message),
                  TextButton(
                    onPressed: _refresh,
                    child: const Text('Reintentar'),
                  ),
                ],
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final applications = snapshot.data!;
          if (applications.isEmpty) {
            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                children: const [
                  SizedBox(height: 180),
                  Center(child: Text('No hay solicitudes de vendedor.')),
                ],
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: applications.length,
              itemBuilder: (context, index) =>
                  _applicationCard(applications[index]),
            ),
          );
        },
      ),
    );
  }
}

class _ReviewConfirmationDialog extends StatefulWidget {
  const _ReviewConfirmationDialog({
    required this.action,
    required this.applicantName,
  });

  final String action;
  final String applicantName;

  @override
  State<_ReviewConfirmationDialog> createState() =>
      _ReviewConfirmationDialogState();
}

class _ReviewConfirmationDialogState extends State<_ReviewConfirmationDialog> {
  final _reasonController = TextEditingController();

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isApproval = widget.action == 'approve';
    return AlertDialog(
      title: Text(isApproval ? 'Aprobar solicitud' : 'Rechazar solicitud'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '¿Confirmas ${isApproval ? 'aprobar' : 'rechazar'} '
              'la solicitud de ${widget.applicantName.isEmpty ? 'este usuario' : widget.applicantName}?',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _reasonController,
              maxLength: 500,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Motivo (obligatorio)',
                border: OutlineInputBorder(),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: _reasonController.text.trim().isEmpty
              ? null
              : () => Navigator.pop(context, _reasonController.text.trim()),
          child: Text(
            isApproval ? 'Confirmar aprobación' : 'Confirmar rechazo',
          ),
        ),
      ],
    );
  }
}
