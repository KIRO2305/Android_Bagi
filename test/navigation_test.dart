import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:campus_courier/app.dart';
import 'package:campus_courier/providers/delivery_store.dart';
import 'package:campus_courier/providers/theme_store.dart';
import 'package:campus_courier/services/device_preferences.dart';

void main() {
  for (final width in [320.0, 800.0]) {
    testWidgets('dispatch, details and history at width $width', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(Size(width, 700));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final prefs = DevicePreferences.inMemory();
      await prefs.setString(
        'orders',
        jsonEncode([
          {
            'id': 'a',
            'address': 'Campus A',
            'items': 'Notebook',
            'price': 12,
            'status': 'new',
            'worker': '',
            'created': '',
            'finished': '',
            'photo': '',
          },
        ]),
      );
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => DeliveryStore(prefs)),
            ChangeNotifierProvider(create: (_) => ThemeStore(prefs)),
          ],
          child: const CampusApp(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Campus A'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Campus A'));
      await tester.pumpAndSettle();
      expect(find.text('Delivery details'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.analytics));
      await tester.pumpAndSettle();
      expect(find.text('Earnings and history'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
