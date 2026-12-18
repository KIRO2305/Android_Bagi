import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/delivery_store.dart';

class DeliveryStatus extends StatelessWidget {
  const DeliveryStatus({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<DeliveryStore>();
    return Column(
      children: [
        if (s.busy) const LinearProgressIndicator(),
        if (s.error != null) ...[
          Text(s.error!),
          TextButton(
            onPressed: () => context.read<DeliveryStore>().refresh(),
            child: const Text('Retry'),
          ),
        ],
      ],
    );
  }
}
