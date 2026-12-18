import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../services/device_preferences.dart';
import '../models/delivery.dart';
import '../services/delivery_api.dart';

class DeliveryStore extends ChangeNotifier {
  DeliveryStore(this.prefs, {DeliveryApi? api}) : api = api ?? DeliveryApi() {
    try {
      _orders = (jsonDecode(prefs.getString('orders') ?? '[]') as List)
          .map((e) => Delivery.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {
      _orders = [];
    }
    _started = prefs.getString('route_started');
    if (active != null) _online = true;
  }
  final DevicePreferences prefs;
  final DeliveryApi api;
  List<Delivery> _orders = [];
  List<Delivery> get orders => List.unmodifiable(_orders);
  final _skipped = <String>{};
  String? _started, _offered;
  bool _online = false, _disposed = false, _reading = false;
  bool busy = false, sending = false, cacheFailed = false;
  String? error;
  bool get online => _online;
  bool get skippedAny => _skipped.isNotEmpty;
  Delivery? get active => _orders.where((o) => o.isActive).firstOrNull;
  bool get started => active != null && _started == active!.id;
  Delivery? get current {
    if (active != null) return active;
    if (!_online) return null;
    return _orders.where((o) => o.id == _offered && o.isAvailable).firstOrNull;
  }

  void _publish() {
    if (!_disposed) notifyListeners();
  }

  void _select() {
    if (!_online || active != null) {
      _offered = null;
      return;
    }
    final pool = _orders.where(
      (o) => o.isAvailable && !_skipped.contains(o.id),
    );
    if (!pool.any((o) => o.id == _offered)) _offered = pool.firstOrNull?.id;
  }

  void toggle() {
    if (active != null || sending) return;
    _online = !_online;
    _skipped.clear();
    _select();
    _publish();
    if (_online) unawaited(refresh());
  }

  void skip(String id) {
    if (sending || current?.id != id || active != null) return;
    _skipped.add(id);
    _select();
    _publish();
  }

  void restoreOffers() {
    _skipped.clear();
    _select();
    _publish();
  }

  Future<void> start(String id) async {
    if (active?.id != id || active?.status != 'accepted') return;
    _started = id;
    _publish();
    try {
      if (!await prefs.setString('route_started', id)) cacheFailed = true;
    } catch (_) {
      cacheFailed = true;
    }
    _publish();
  }

  Future<void> _persist() async {
    try {
      cacheFailed = !await prefs.setString(
        'orders',
        jsonEncode(_orders.map((e) => e.toJson()).toList()),
      );
    } catch (_) {
      cacheFailed = true;
    }
  }

  int _revision = 0;
  Future<void> refresh({bool quiet = false}) async {
    if (_disposed || _reading || sending) return;
    _reading = true;
    final revision = _revision;
    if (!quiet) {
      busy = true;
      error = null;
      _publish();
    }
    try {
      final result = await api.load();
      if (_disposed || revision != _revision) return;
      _orders = result;
      if (active != null) _online = true;
      _select();
      error = null;
      await _persist();
    } catch (_) {
      if (revision == _revision) {
        error = 'Нет связи с сервером. Показаны сохранённые данные.';
      }
    } finally {
      _reading = false;
      busy = false;
      _publish();
    }
  }

  Future<bool> advance(Delivery order, {String photo = ''}) async {
    if (sending ||
        busy ||
        current?.id != order.id ||
        current?.status != order.status ||
        order.isDelivered ||
        (order.status == 'accepted' && !started) ||
        (order.status == 'in_transit' && photo.isEmpty)) {
      return false;
    }
    _revision++;
    sending = true;
    error = null;
    _publish();
    try {
      final json = await api.request('/advance', {
        'id': order.id,
        'worker': Delivery.courierId,
        'expected': order.status,
        'photo': photo,
      });
      final next = Delivery.fromJson(json as Map<String, dynamic>);
      if (next.id != order.id) throw const FormatException();
      _orders = [
        for (final row in _orders)
          if (row.id == next.id) next else row,
      ];
      if (next.status != 'accepted' || order.isAvailable) _started = null;
      _select();
      await _persist();
      return true;
    } catch (_) {
      error =
          'Не удалось изменить статус. Обнови заказы и проверь подключение.';
      return false;
    } finally {
      sending = false;
      _publish();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
