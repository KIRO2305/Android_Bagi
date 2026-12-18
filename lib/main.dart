import 'providers/delivery_store.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'services/device_preferences.dart';

import 'app.dart';
import 'providers/theme_store.dart';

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
  final deliveryPrefs = prefs ?? DevicePreferences.inMemory();
  final kit = ThemeStore(deliveryPrefs);
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => DeliveryStore(deliveryPrefs)..refresh(),
        ),
        ChangeNotifierProvider(create: (_) => kit),
      ],
      child: const CampusApp(),
    ),
  );
}
