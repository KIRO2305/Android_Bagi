import 'orders_screen.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/catalog.dart';
import '../widgets/budget_panel.dart';
import '../widgets/kit_badge.dart';
import '../widgets/product_rows.dart';
import '../widgets/status_panel.dart';
import 'settings_screen.dart';

class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key});

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  final _search = TextEditingController();
  Timer? _debounce;
  String _query = '';

  void _filter(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) setState(() => _query = value.trim().toLowerCase());
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _settings() {
    FocusScope.of(context).unfocus();
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const SettingsScreen()));
  }

  Widget _header(Catalog catalog, int count) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BudgetPanel(onEdit: _settings),
        const SizedBox(height: 16),
        const StatusPanel(),
        if (catalog.items.isNotEmpty || catalog.state == LoadState.success) ...[
          TextField(
            key: const Key('search'),
            controller: _search,
            onChanged: _filter,
            decoration: InputDecoration(
              hintText: 'Search products or categories',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: ValueListenableBuilder<TextEditingValue>(
                valueListenable: _search,
                builder: (context, value, _) => value.text.isEmpty
                    ? const SizedBox.shrink()
                    : IconButton(
                        tooltip: 'Clear search',
                        onPressed: () {
                          _debounce?.cancel();
                          _search.clear();
                          setState(() => _query = '');
                        },
                        icon: const Icon(Icons.close),
                      ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            children: [
              Text(
                _query.isEmpty ? 'Catalog' : 'Results',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              Text(
                '$count ${count == 1 ? 'product' : 'products'}',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          if (count == 0)
            const Padding(
              padding: EdgeInsets.only(top: 20),
              child: Text('No products found.'),
            ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<Catalog>();
    final products = catalog.items
        .where((p) => '${p.title} ${p.category}'.toLowerCase().contains(_query))
        .toList();
    final feed = RefreshIndicator(
      onRefresh: () => context.read<Catalog>().load(),
      child: CustomScrollView(
        key: const PageStorageKey('catalog-scroll'),
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
            sliver: SliverToBoxAdapter(
              child: _header(catalog, products.length),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
            sliver: ProductRows(products: products),
          ),
        ],
      ),
    );
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Campus Store',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.tune_rounded),
            onPressed: _settings,
          ),
          IconButton(
            tooltip: 'Orders',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => const OrdersScreen()),
            ),
            icon: const Icon(Icons.local_shipping_outlined),
          ),
          const KitBadge(),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: feed,
          ),
        ),
      ),
    );
  }
}
