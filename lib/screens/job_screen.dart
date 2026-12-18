import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/delivery_store.dart';
import '../services/device_preferences.dart';
import '../models/delivery.dart';
import '../widgets/delivery_status.dart';
import '../widgets/delivery_proof.dart';
class JobScreen extends StatelessWidget {
  const JobScreen({super.key, required this.id});
  final String id;
  Future<void> advance(BuildContext context, Delivery o) async {
    final s = context.read<DeliveryStore>();
    String photo = '';
    try {
      if (o.status == 'in_transit') {
        final f = await DevicePreferences.channel.invokeMethod<String>('photo');
        if (f == null) return;
        photo = f;
      }
      await s.send('/advance', {
        'id': id,
        'worker': Delivery.courierId,
        'expected': o.status,
        'photo': photo,
      });
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('$e')));
      }
    }
  }

  Future<void> route(BuildContext context, Delivery o) async {
    try {
      await DevicePreferences.channel.invokeMethod<bool>('route', {
        'address': o.address,
      });
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('$e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<DeliveryStore>();
    final matches = s.orders.where((o) => o.id == id);
    if (matches.isEmpty) {
      return const Scaffold(body: Center(child: Text('Order unavailable')));
    }
    final o = matches.first;
    return Scaffold(
      appBar: AppBar(title: const Text('Delivery details')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const DeliveryStatus(),
          Text(o.items),
          Text('Pickup: Campus store (demo)'),
          Text('Customer: Demo buyer'),
          Text('Destination: ${o.address}'),
          Text('Status: ${o.status}'),
          const Text('Delivery fee: 1000 KZT (demo)'),
          OutlinedButton(
            onPressed: () => route(context, o),
            child: const Text('Open route in Maps'),
          ),
          if (!o.isDelivered)
            FilledButton(
              onPressed: s.busy ? null : () => advance(context, o),
              child: Text(
                o.status == 'new'
                    ? 'Accept order'
                    : o.status == 'accepted'
                    ? 'Start delivery'
                    : 'Take photo and complete',
              ),
            ),
          if (o.photo.isNotEmpty)
            DeliveryProof(photo: o.photo),
        ],
      ),
    );
  }
}

