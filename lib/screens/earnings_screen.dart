import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/delivery_store.dart';
import '../models/delivery.dart';
class EarningsScreen extends StatelessWidget {
  const EarningsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<DeliveryStore>();
    final done = s.orders
        .where((o) => o.isMine && o.isDelivered)
        .toList();
    final now = DateTime.now();
    final today = done.where((o) {
      final d = DateTime.tryParse(o.finished)?.toLocal();
      return d != null &&
          d.year == now.year &&
          d.month == now.month &&
          d.day == now.day;
    }).length;
    return Scaffold(
      appBar: AppBar(title: const Text('Earnings and history')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Today: ${today * Delivery.deliveryFee} KZT'),
          Text('Completed today: $today'),
          Text('All time: ${done.length * Delivery.deliveryFee} KZT'),
          for (final o in done)
            ListTile(
              title: Text(o.address),
              subtitle: Text(o.finished),
              trailing: const Text('1000 KZT'),
            ),
        ],
      ),
    );
  }
}
