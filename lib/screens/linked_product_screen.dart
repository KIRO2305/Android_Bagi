import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/catalog.dart';
import '../widgets/status_panel.dart';
import 'product_screen.dart';

class LinkedProductScreen extends StatelessWidget {
  const LinkedProductScreen({super.key, required this.id});
  final int id;

  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<Catalog>();
    final product = catalog.find(id);
    if (product != null) return ProductScreen(product: product);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Product', overflow: TextOverflow.ellipsis),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (catalog.state == LoadState.success)
              Text('Product #$id was not found.', textAlign: TextAlign.center)
            else
              const StatusPanel(),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Back to catalog'),
            ),
          ],
        ),
      ),
    );
  }
}
