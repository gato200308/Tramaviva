import 'package:flutter/material.dart';

class SellerHomeActions extends StatelessWidget {
  const SellerHomeActions({super.key, required this.role});

  final String role;

  @override
  Widget build(BuildContext context) {
    if (role.trim().toLowerCase() != 'vendedor') {
      return const SizedBox.shrink();
    }

    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 12,
      runSpacing: 8,
      children: [
        ElevatedButton.icon(
          onPressed: () => Navigator.pushNamed(context, '/subir_producto'),
          icon: const Icon(Icons.add_box_outlined),
          label: const Text('Publicar producto'),
        ),
        ElevatedButton.icon(
          onPressed: () => Navigator.pushNamed(context, '/editar_productos'),
          icon: const Icon(Icons.inventory_2_outlined),
          label: const Text('Mis productos'),
        ),
      ],
    );
  }
}
