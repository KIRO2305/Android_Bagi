import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/catalog.dart';

class StatusPanel extends StatelessWidget {
  const StatusPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<Catalog>();
    return switch (catalog.state) {
      LoadState.loading => const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      ),
      LoadState.error => Card(
        elevation: 0,
        margin: const EdgeInsets.only(bottom: 12),
        color: Theme.of(context).colorScheme.errorContainer,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                catalog.items.isEmpty
                    ? 'Catalog unavailable'
                    : 'Showing saved products',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              Text(catalog.message),
              const SizedBox(height: 12),
              FilledButton.icon(
                key: const Key('retry'),
                onPressed: () => context.read<Catalog>().load(),
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
      LoadState.success =>
        catalog.cacheFailed
            ? const Text(
                'Catalog loaded, but the offline copy could not be updated.',
              )
            : const SizedBox.shrink(),
    };
  }
}
