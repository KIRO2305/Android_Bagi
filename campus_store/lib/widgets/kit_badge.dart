import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/kit_store.dart';
import '../screens/cart_screen.dart';
import '../theme/app_theme.dart';

class KitBadge extends StatelessWidget {
  const KitBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final count = context.watch<KitStore>().count;
    return Padding(
      padding: const EdgeInsets.only(right: 12),
      child: IconButton(
        tooltip: 'Open my kit',
        onPressed: () => Navigator.of(
          context,
        ).push(MaterialPageRoute<void>(builder: (_) => const CartScreen())),
        icon: Badge(
          backgroundColor: violet,
          textColor: Colors.white,
          isLabelVisible: count > 0,
          label: Text(
            count > 99 ? '99+' : '$count',
            key: const Key('kit-count'),
          ),
          child: const Icon(Icons.shopping_bag_outlined),
        ),
      ),
    );
  }
}
