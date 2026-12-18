import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:campus_courier/app.dart';
import 'package:campus_courier/providers/delivery_store.dart';
import 'package:campus_courier/providers/theme_store.dart';
import 'package:campus_courier/services/device_preferences.dart';
import 'package:campus_courier/services/delivery_api.dart';
import 'package:campus_courier/models/delivery.dart';

class DispatchApi extends DeliveryApi {
  bool offline = false;
  final rows = [
    for (final id in ['1', '2'])
      Delivery(
        id,
        id == '1' ? 'ЖК Алатау, дом 12' : 'Общежитие № 2',
        'Кофе × 2, сэндвич × 1',
        5,
        'new',
        '',
        '',
        '',
        '',
      ),
  ];
  @override
  Future<List<Delivery>> load() async {
    if (offline) throw Exception('offline');
    return [...rows];
  }

  @override
  Future<Object?> request(String path, [Map<String, dynamic>? data]) async {
    final i = rows.indexWhere((r) => r.id == data!['id']);
    final o = rows[i];
    expect(data!['expected'], o.status);
    final next = {
      'new': 'accepted',
      'accepted': 'in_transit',
      'in_transit': 'delivered',
    }[o.status]!;
    final updated = Delivery.fromJson({
      ...o.toJson(),
      'worker': Delivery.courierId,
      'status': next,
      'photo': data['photo'],
      'finished': DateTime.now().toIso8601String(),
    });
    rows[i] = updated;
    return updated.toJson();
  }
}

void main() {
  test(
    'skip is local, start survives reload, completion requires a photo',
    () async {
      final api = DispatchApi();
      final prefs = DevicePreferences.inMemory();
      final s = DeliveryStore(prefs, api: api);
      await s.refresh();
      expect(s.current, isNull);
      s.toggle();
      await Future<void>.delayed(Duration.zero);
      expect(s.current!.id, '1');
      s.skip('1');
      expect(s.current!.id, '2');
      expect(api.rows.first.status, 'new');
      expect(await s.advance(s.current!), true);
      expect(await s.advance(s.current!), false);
      await s.start('2');
      final restored = DeliveryStore(prefs, api: api);
      expect(restored.online, true);
      expect(restored.started, true);
      expect(await restored.advance(restored.current!), true);
      expect(restored.current!.status, 'in_transit');
      expect(await restored.advance(restored.current!), false);
      expect(await restored.advance(restored.current!, photo: 'Zg=='), true);
      expect(restored.orders.last.isDelivered, true);
      api.offline = true;
      await restored.refresh();
      expect(restored.error, isNotNull);
      expect(restored.orders.last.isDelivered, true);
      api.offline = false;
      await restored.refresh();
      expect(restored.error, isNull);
    },
  );
  for (final width in [320.0, 800.0]) {
    testWidgets('on shift to dropoff and history $width', (tester) async {
      await tester.binding.setSurfaceSize(Size(width, 700));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final prefs = DevicePreferences.inMemory();
      final api = DispatchApi();
      final s = DeliveryStore(prefs, api: api);
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => s),
            ChangeNotifierProvider(create: (_) => ThemeStore(prefs)),
          ],
          child: const CampusApp(),
        ),
      );
      Future<void> tap(Finder f) async {
        await tester.ensureVisible(f);
        await tester.pumpAndSettle();
        await tester.tap(f);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      await tap(find.text('Выйти на линию'));
      expect(find.text('Новый заказ'), findsOneWidget);
      await tap(find.text('Пропустить'));
      expect(find.text('Общежитие № 2'), findsOneWidget);
      await tap(find.byIcon(Icons.shopping_bag_outlined));
      expect(find.text('Детали заказа'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tap(find.text('Принять'));
      await tap(find.text('Старт'));
      expect(find.text('В магазин · A'), findsOneWidget);
      await tap(find.text('Забрал'));
      expect(find.text('К клиенту · B'), findsOneWidget);
      await tester.drag(find.byType(ListView).first, const Offset(0, 600));
      await tester.pumpAndSettle();
      await tap(find.byIcon(Icons.receipt_long_outlined));
      expect(find.text('Доход и история'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
