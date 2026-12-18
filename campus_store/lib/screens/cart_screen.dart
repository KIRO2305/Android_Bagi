import '../providers/delivery_store.dart';
import 'orders_screen.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/cart_line.dart';
import '../models/product.dart';
import '../providers/kit_store.dart';
import '../widgets/budget_panel.dart';
import '../widgets/product_photo.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final kit = context.watch<KitStore>();
    final lines = kit.lines;
    return Scaffold(
      appBar: AppBar(
        title: const Text('My kit', overflow: TextOverflow.ellipsis),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                const BudgetPanel(),
                const SizedBox(height: 24),
                if (lines.isEmpty) ...[
                  const SizedBox(height: 36),
                  const Icon(Icons.shopping_bag_outlined, size: 68),
                  const SizedBox(height: 16),
                  Text(
                    'Your kit is empty',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      'Add a product to start planning your semester.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ] else ...[
                  for (final line in lines) _LineCard(line),
                  const SizedBox(height: 10),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: 10,
                    children: [
                      Text(
                        'Total (USD)',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      Text(
                        usd(kit.total),
                        key: const Key('total'),
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Text('Demo orders only. No real payments.'),
                ],
                if (lines.isNotEmpty)
                  FilledButton(
                    onPressed: context.watch<DeliveryStore>().busy
                        ? null
                        : () async {
                            final address = await showDialog<String>(
                              context: context,
                              builder: (_) => const AddressDialog(),
                            );
                            if (address == null || !context.mounted) return;
                            final s = context.read<DeliveryStore>();
                            final ok = await s.send('/orders', {
                              'address': address,
                              'items': lines
                                  .map(
                                    (l) => '${l.product.title} x${l.quantity}',
                                  )
                                  .join(', '),
                              'price': kit.total / 100,
                            });
                            if (!context.mounted) return;
                            if (ok) {
                              for (final l in lines) {
                                kit.remove(l.product.id);
                              }
                              Navigator.push(
                                context,
                                MaterialPageRoute<void>(
                                  builder: (_) => const OrdersScreen(),
                                ),
                              );
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(s.error ?? 'Order failed'),
                                ),
                              );
                            }
                          },
                    child: const Text('Place demo order'),
                  ),
                const SizedBox(height: 22),
                FilledButton(
                  onPressed: () =>
                      Navigator.of(context).popUntil((r) => r.isFirst),
                  child: const Text('Browse catalog'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LineCard extends StatelessWidget {
  const _LineCard(this.line);

  final CartLine line;

  @override
  Widget build(BuildContext context) {
    final product = line.product;
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      color: Theme.of(context).colorScheme.surface,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: [
                SizedBox.square(dimension: 74, child: ProductPhoto(product)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.title,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text('${usd(product.cents)} each'),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 18),
            SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      IconButton(
                        tooltip: 'Decrease',
                        onPressed: () =>
                            context.read<KitStore>().decrease(product.id),
                        icon: const Icon(Icons.remove),
                      ),
                      Text(
                        '${line.quantity}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      IconButton(
                        tooltip: 'Increase',
                        onPressed: line.quantity < CartLine.maxQuantity
                            ? () => context.read<KitStore>().add(product)
                            : null,
                        icon: const Icon(Icons.add),
                      ),
                    ],
                  ),
                  Text(
                    usd(line.subtotal),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  IconButton(
                    tooltip: 'Remove item',
                    onPressed: () =>
                        context.read<KitStore>().remove(product.id),
                    icon: const Icon(Icons.delete_outline),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AddressDialog extends StatefulWidget {
  const AddressDialog({super.key});
  @override
  State<AddressDialog> createState() => _AddressDialogState();
}

class _AddressDialogState extends State<AddressDialog> {
  final c = TextEditingController();
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Delivery address'),
    content: TextField(
      controller: c,
      decoration: const InputDecoration(labelText: 'Demo address'),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () {
          if (c.text.trim().isNotEmpty) Navigator.pop(context, c.text.trim());
        },
        child: const Text('Confirm'),
      ),
    ],
  );
}
