import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/delivery_store.dart';

class DeliveryStatus extends StatelessWidget {
  const DeliveryStatus({super.key});
  @override
  Widget build(BuildContext context) {
    final state = context.watch<DeliveryStore>();
    if (state.busy) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (state.error != null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              Text(
                state.orders.isEmpty
                    ? 'Dispatch unavailable'
                    : 'Showing saved orders',
              ),
              Text(state.error!, maxLines: 5, overflow: TextOverflow.ellipsis),
              FilledButton(
                onPressed: () => context.read<DeliveryStore>().refresh(),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(
        state.cacheFailed
            ? 'Connected • offline cache unavailable'
            : 'Connected • orders loaded',
      ),
    );
  }
}
