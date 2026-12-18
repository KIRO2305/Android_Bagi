import 'package:flutter/material.dart';

import '../models/product.dart';

class ProductPhoto extends StatelessWidget {
  const ProductPhoto(this.product, {super.key, this.animate = false});
  final Product product;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    const missing = Center(
      child: Icon(
        Icons.image_not_supported_outlined,
        color: Color(0xFF9494A8),
        size: 32,
      ),
    );
    final picture = Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: product.imageUrl.isEmpty
          ? missing
          : Image.network(
              product.imageUrl,
              fit: BoxFit.contain,
              semanticLabel: product.title,
              errorBuilder: (_, _, _) => missing,
            ),
    );
    return animate
        ? Hero(tag: 'kit-photo-${product.id}', child: picture)
        : picture;
  }
}
