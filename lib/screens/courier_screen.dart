import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/delivery_store.dart';
import '../services/device_preferences.dart';
import '../providers/theme_store.dart';
import '../models/delivery.dart';
import '../widgets/delivery_status.dart';
import '../widgets/delivery_proof.dart';

class CourierScreen extends StatefulWidget {
  const CourierScreen({super.key});
  @override
  State<CourierScreen> createState() => _CourierScreenState();
}
class _CourierScreenState extends State<CourierScreen> {
  Timer? _debounce;
  String _query = '';
  @override
  void dispose() { _debounce?.cancel(); super.dispose(); }
  void _search(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) setState(() => _query = value.trim().toLowerCase());
    });
  }
  @override
  Widget build(BuildContext context) {
    final s = context.watch<DeliveryStore>();
    final active = s.orders
        .where((o) => o.isActive)
        .length;
    final visible = s.orders.where((o) =>
      (o.isAvailable || o.isMine) &&
      (o.address.toLowerCase().contains(_query) || o.items.toLowerCase().contains(_query))
    ).toList();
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
            const SizedBox(height: 12),
            TextField(onChanged: _search, decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search address or items')),
            if (visible.isEmpty && !s.busy) const Padding(padding: EdgeInsets.all(16), child: Text('No matching orders')),
            for (final o in visible)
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
