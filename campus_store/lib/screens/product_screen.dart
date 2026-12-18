import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/cart_line.dart';
import '../models/product.dart';
import '../providers/kit_store.dart';
import '../widgets/kit_badge.dart';
import '../widgets/product_photo.dart';

class ProductScreen extends StatelessWidget {
  const ProductScreen({super.key, required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final kit = context.watch<KitStore>();
    final count = kit.quantity(product.id);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Product', overflow: TextOverflow.ellipsis),
        actions: const [KitBadge()],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 32),
              children: [
                SizedBox(
                  height: (MediaQuery.sizeOf(context).height * .32)
                      .clamp(156, 320)
                      .toDouble(),
                  child: ProductPhoto(product, animate: true),
                ),
                const SizedBox(height: 20),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    Text(
                      product.category.toUpperCase(),
                      style: TextStyle(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                      ),
                    ),
                    if (product.reviewCount > 0)
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 4,
                        children: [
                          const Icon(
                            Icons.star_rounded,
                            color: Color(0xFFE8A12C),
                            size: 18,
                          ),
                          Text(
                            '${product.rating.toStringAsFixed(1)}  ·  ${product.reviewCount} reviews',
                          ),
                        ],
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  product.title,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    height: 1.15,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  usd(product.cents),
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  key: const Key('add-product'),
                  onPressed: count >= CartLine.maxQuantity
                      ? null
                      : () => context.read<KitStore>().add(product),
                  child: Text(
                    count == 0
                        ? 'Add to kit'
                        : count >= CartLine.maxQuantity
                        ? 'Limit reached'
                        : 'Add another  ·  $count in kit',
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  kit.storageError
                      ? 'Could not save to this device.'
                      : kit.saving
                      ? 'Saving…'
                      : '${usd(kit.remaining.abs())} ${kit.remaining < 0 ? 'over budget' : 'left in your budget'}',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                if (product.description.isNotEmpty)
                  Text(
                    product.description,
                    style: theme.textTheme.bodyLarge?.copyWith(height: 1.5),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
