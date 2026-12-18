import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/delivery_store.dart';
import '../services/device_preferences.dart';
import '../widgets/route_map.dart';
import '../widgets/delivery_proof.dart';

class JobScreen extends StatelessWidget {
  const JobScreen({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context) {
    final s = context.watch<DeliveryStore>();
    final o = s.orders.where((row) => row.id == id).firstOrNull;
    final toB = o?.status == 'in_transit' || o?.isDelivered == true;
    return Scaffold(
      appBar: AppBar(title: const Text('Детали заказа')),
      body: o == null
          ? const Center(child: Text('Заказ недоступен'))
          : ListView(
              padding: const EdgeInsets.all(18),
              children: [
                RouteMap(
                  toB
                      ? Leg.dropoff
                      : o.isAvailable
                      ? Leg.offer
                      : Leg.pickup,
                ),
                const SizedBox(height: 18),
                const Text(
                  'Доставка  •  1 000 ₸',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                const Text('A   $pickup'),
                Text('B   ${o.address}'),
                const Divider(height: 32),
                Text(o.items),
                const SizedBox(height: 18),
                if (toB && !o.isDelivered)
                  OutlinedButton(
                    onPressed: () async {
                      try {
                        await DevicePreferences.channel.invokeMethod<bool>(
                          'route',
                          {'address': o.address},
                        );
                      } catch (_) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Карты недоступны')),
                          );
                        }
                      }
                    },
                    child: const Text('Открыть адрес B в картах'),
                  ),
                if (o.photo.isNotEmpty) DeliveryProof(photo: o.photo),
              ],
            ),
    );
  }
}
