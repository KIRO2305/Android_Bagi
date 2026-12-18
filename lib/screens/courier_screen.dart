import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/delivery_store.dart';
import '../providers/theme_store.dart';
import '../widgets/delivery_status.dart';
import 'job_screen.dart';
import 'earnings_screen.dart';

class CourierScreen extends StatefulWidget {
  const CourierScreen({super.key});
  @override
  State<CourierScreen> createState() => _CourierScreenState();
}

class _CourierScreenState extends State<CourierScreen> {
  Timer? _debounce;
  String _query = '';
  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  void _search(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) setState(() => _query = value.trim().toLowerCase());
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<DeliveryStore>();
    final active = s.orders.where((o) => o.isActive).length;
    final visible = s.orders
        .where(
          (o) =>
              (o.isAvailable || o.isMine) &&
              (o.address.toLowerCase().contains(_query) ||
                  o.items.toLowerCase().contains(_query)),
        )
        .toList();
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
            TextField(
              onChanged: _search,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Search address or items',
              ),
            ),
            if (visible.isEmpty && !s.busy)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text('No matching orders'),
              ),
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
