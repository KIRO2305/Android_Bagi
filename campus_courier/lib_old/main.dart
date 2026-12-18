import 'providers/delivery_store.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'services/device_preferences.dart';

import 'app.dart';
import 'providers/catalog.dart';
import 'providers/kit_store.dart';
import 'services/local_cache.dart';
import 'services/product_api.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  DevicePreferences? prefs;
  try {
    prefs = await DevicePreferences.getInstance().timeout(
      const Duration(seconds: 5),
    );
  } catch (_) {
    debugPrint('Preferences unavailable. Starting in memory.');
  }
  final cache = LocalCache(prefs);
  final deliveryPrefs = prefs ?? DevicePreferences.inMemory();
  final kit = KitStore(cache);
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => DeliveryStore(deliveryPrefs)..refresh(),
        ),
        ChangeNotifierProvider(create: (_) => kit),
        ChangeNotifierProvider(
          create: (_) => Catalog(ProductApi(http.Client()), cache)..load(),
        ),
      ],
      child: const CampusApp(),
    ),
  );
}
