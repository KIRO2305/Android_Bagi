import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/delivery_store.dart';
import '../services/device_preferences.dart';
import '../providers/theme_store.dart';
import '../models/delivery.dart';
import '../widgets/delivery_status.dart';

class CourierScreen extends StatelessWidget {
  const CourierScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<DeliveryStore>();
    final active = s.orders
        .where((o) => o.worker == 'demo-courier' && o.status != 'delivered')
        .length;
    return Scaffold(
      appBar: AppBar(
        title: Text('Courier • $active active'),
        actions: [
          IconButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => const EarningsScreen()),
            ),
            icon: const Icon(Icons.analytics),
          ),
          IconButton(
            onPressed: () => context.read<ThemeStore>().changeTheme(
              !context.read<ThemeStore>().isDark,
            ),
            icon: const Icon(Icons.dark_mode),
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
            FilledButton(
              onPressed: s.busy ? null : s.refresh,
              child: const Text('Refresh dispatch'),
            ),
            for (final o in s.orders.where(
              (o) => o.status == 'new' || o.worker == 'demo-courier',
            ))
              Card(
                child: ListTile(
                  title: Text(o.address),
                  subtitle: Text('${o.items}\n${o.status}'),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => JobScreen(id: o.id),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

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
        'worker': 'demo-courier',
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
          if (o.status != 'delivered')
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
            Image.memory(
              base64Decode(o.photo),
              errorBuilder: (_, _, _) => const Text('Photo unavailable'),
            ),
        ],
      ),
    );
  }
}

class EarningsScreen extends StatelessWidget {
  const EarningsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<DeliveryStore>();
    final done = s.orders
        .where((o) => o.worker == 'demo-courier' && o.status == 'delivered')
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
          Text('Today: ${today * 1000} KZT'),
          Text('Completed today: $today'),
          Text('All time: ${done.length * 1000} KZT'),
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
