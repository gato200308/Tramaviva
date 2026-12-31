import 'package:flutter/material.dart';
import 'screens/login.dart';
import 'screens/home_screen.dart';
import 'screens/subir_producto_screen.dart';
import 'screens/editar_productos_screen.dart';
import 'utils/app_navigation.dart';
import 'config/app_theme.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: appNavigatorKey,
      title: 'Tramaviva',
      theme: AppTheme.light,
      home: const HomeScreen(),
      debugShowCheckedModeBanner: false,
      routes: {
        '/login': (context) => const LoginScreen(),
        '/subir_producto': (context) => const SubirProductoScreen(),
        '/editar_productos': (context) => const EditarProductosScreen(),
      },
    );
  }
}
