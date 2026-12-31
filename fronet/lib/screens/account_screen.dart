import 'package:flutter/material.dart';
import '../services/api_client.dart';
import '../services/session_service.dart';
import '../config/app_theme.dart';
import '../widgets/seller_application_panel.dart';
import 'edit_profile_screen.dart';
import 'history_screen.dart';
import 'admin_seller_applications_screen.dart';

const kBeige = AppColors.cream;
const kMarron = AppColors.terracotta;
const kAzul = AppColors.charcoal;
const kDorado = AppColors.terracotta;
const kTexto = AppColors.charcoal;

class AccountScreen extends StatelessWidget {
  final String nombre;
  final String correo;
  final String direccion;
  final String telefono;
  final String rol;

  const AccountScreen({
    super.key,
    required this.nombre,
    required this.correo,
    required this.direccion,
    required this.telefono,
    required this.rol,
  });

  Future<void> _logout(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    var serverRevoked = false;
    String? warning;

    try {
      final response = await ApiClient.postJson(
        '/auth/logout.php',
        authenticated: true,
      );
      if (response.statusCode == 401) return;
      serverRevoked = response.statusCode == 200;
      if (!serverRevoked) {
        warning = ApiClient.messageFor(
          response.statusCode,
          fallback: 'No se pudo confirmar el cierre de sesión en el servidor.',
          responseBody: response.body,
        );
      }
    } on ApiException catch (exception) {
      if (exception.statusCode == 401) return;
      warning = ApiClient.messageFor(exception.statusCode);
    } catch (_) {
      warning = 'No se pudo contactar al servidor; se cerró la sesión local.';
    }

    await SessionService.clearSession();
    if (!context.mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
    if (!serverRevoked && warning != null) {
      messenger.showSnackBar(SnackBar(content: Text(warning)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBeige,
      appBar: AppBar(
        title: const Text('Tramaviva', style: TextStyle(color: kBeige)),
        backgroundColor: kMarron,
        foregroundColor: kBeige,
        elevation: 2,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.07),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const SizedBox(height: 24),
                  Text(
                    rol == 'vendedor'
                        ? 'Cuenta de vendedor'
                        : rol == 'admin'
                        ? 'Cuenta de administrador'
                        : 'Cuenta de usuario',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: kMarron,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  CircleAvatar(
                    radius: 45,
                    backgroundColor: kAzul,
                    child: const Icon(
                      Icons.person,
                      color: AppColors.cream,
                      size: 48,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    nombre,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w600,
                      color: kTexto,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    correo,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 16, color: kTexto),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    direccion,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 16, color: kTexto),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    telefono,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 16, color: kTexto),
                  ),
                  if (rol.trim().toLowerCase() == 'usuario') ...[
                    const SizedBox(height: 20),
                    const SellerApplicationPanel(),
                  ],
                  const SizedBox(height: 28),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const HistoryScreen(),
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: kAzul,
                      foregroundColor: AppColors.cream,
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text('Ver Historial'),
                  ),
                  const SizedBox(height: 12),
                  if (rol.trim().toLowerCase() == 'admin') ...[
                    ElevatedButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                const AdminSellerApplicationsScreen(),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: kDorado,
                        foregroundColor: AppColors.cream,
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Panel de administrador'),
                    ),
                    const SizedBox(height: 12),
                  ],
                  ElevatedButton(
                    onPressed: () async {
                      await Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (context) => EditProfileScreen(
                            nombre: nombre,
                            correo: correo,
                            direccion: direccion,
                            telefono: telefono,
                            rol: rol,
                          ),
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: kAzul,
                      foregroundColor: AppColors.cream,
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text('Modificar datos'),
                  ),
                  const SizedBox(height: 12),
                  if (rol == 'vendedor') ...[
                    ElevatedButton(
                      onPressed: () {
                        Navigator.pushNamed(context, '/subir_producto');
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: kDorado,
                        foregroundColor: AppColors.cream,
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Subir productos'),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () {
                        Navigator.pushNamed(context, '/editar_productos');
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: kDorado,
                        foregroundColor: AppColors.cream,
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Editar productos'),
                    ),
                    const SizedBox(height: 12),
                  ],
                  ElevatedButton(
                    onPressed: () => _logout(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.charcoal,
                      foregroundColor: AppColors.cream,
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text('Cerrar sesión'),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
