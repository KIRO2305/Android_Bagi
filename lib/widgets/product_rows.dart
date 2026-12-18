import 'package:flutter/material.dart';

import '../models/product.dart';
import '../screens/product_screen.dart';
import 'product_card.dart';

class ProductRows extends StatelessWidget {
  const ProductRows({super.key, required this.products});

  final List<Product> products;

  Widget _card(BuildContext context, int index) {
    if (index >= products.length) return const SizedBox.shrink();
    final p = products[index];
    return ProductCard(
      key: ValueKey('product-${p.id}'),
      product: p,
      onOpen: () {
        FocusScope.of(context).unfocus();
        Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => ProductScreen(product: p)),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final largeText = MediaQuery.textScalerOf(context).scale(14) > 18;
    return SliverLayoutBuilder(
      builder: (context, constraints) {
        // Let each row grow to fit its tallest child, even at large text sizes.
        final width = constraints.crossAxisExtent + 32;
        final columns = (width / (largeText ? 260 : 164))
            .floor()
            .clamp(1, 4)
            .toInt();
        return SliverList.builder(
          itemCount: (products.length / columns).ceil(),
          itemBuilder: (context, row) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var col = 0; col < columns; col++) ...[
                  if (col > 0) const SizedBox(width: 12),
                  Expanded(child: _card(context, row * columns + col)),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
