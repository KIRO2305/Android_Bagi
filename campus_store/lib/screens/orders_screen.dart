import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/delivery_store.dart';
import '../widgets/delivery_status.dart';

class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<DeliveryStore>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Order tracking'),
        actions: [
          IconButton(
            onPressed: () => context.read<DeliveryStore>().refresh(),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: s.refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            const DeliveryStatus(),
            if (s.orders.isEmpty) const Text('No orders yet'),
            for (final o in s.orders)
              Card(
                child: ListTile(
                  title: Text(o.items),
                  subtitle: Text('${o.address}\n${o.status} • ${o.worker}'),
                  trailing: Text('\$${o.price.toStringAsFixed(2)}'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
