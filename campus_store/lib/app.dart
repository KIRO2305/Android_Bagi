import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/kit_store.dart';
import 'screens/catalog_screen.dart';
import 'screens/linked_product_screen.dart';
import 'services/product_link.dart';
import 'theme/app_theme.dart';

class CampusApp extends StatefulWidget {
  const CampusApp({super.key, this.links = const Stream<Uri>.empty()});
  final Stream<Uri> links;

  @override
  State<CampusApp> createState() => _CampusAppState();
}

class _CampusAppState extends State<CampusApp> {
  final _navigator = GlobalKey<NavigatorState>();
  late final StreamSubscription<Uri> _subscription;

  @override
  void initState() {
    super.initState();
    _subscription = widget.links.listen(
      _open,
      onError: (Object _) {
        debugPrint('Could not open the incoming product link.');
      },
    );
  }

  void _open(Uri uri) {
    final id = productIdFromLink(uri);
    if (id == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _navigator.currentState?.pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => LinkedProductScreen(id: id)),
        (route) => route.isFirst,
      );
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = context.select<KitStore, bool>((kit) => kit.isDark);
    return MaterialApp(
      navigatorKey: _navigator,
      debugShowCheckedModeBanner: false,
      title: 'Campus Store',
      theme: campusTheme(Brightness.light),
      darkTheme: campusTheme(Brightness.dark),
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      home: const CatalogScreen(),
    );
  }
}
