import 'package:flutter/material.dart';
import '../services/history_service.dart';
import '../utils/price_formatter.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final history = HistoryService().purchases;

    return Scaffold(
      appBar: AppBar(title: const Text('Historial de Compras')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: history.isEmpty
              ? const Center(child: Text('Aún no hay compras registradas'))
              : ListView.builder(
                  itemCount: history.length,
                  itemBuilder: (context, i) {
                    final purchase = history[i];
                    return Card(
                      margin: const EdgeInsets.all(8),
                      child: ListTile(
                        title: Text(
                          'Compra ${i + 1} · ${formatCop(purchase.total)}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          '${purchase.date}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        onTap: () {
                          showModalBottomSheet(
                            context: context,
                            builder: (_) => ListView(
                              padding: const EdgeInsets.all(16),
                              children: purchase.items
                                  .map(
                                    (product) => ListTile(
                                      title: Text(product.name),
                                      trailing: Text(formatCop(product.price)),
                                    ),
                                  )
                                  .toList(),
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
        ),
      ),
    );
  }
}
