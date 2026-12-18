import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../services/device_preferences.dart';
import '../models/delivery.dart';
import '../services/delivery_api.dart';

class DeliveryStore extends ChangeNotifier {
  DeliveryStore(this.prefs) {
    try {
      _orders = (jsonDecode(prefs.getString('orders') ?? '[]') as List)
          .map((e) => Delivery.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {}
  }
  final DevicePreferences prefs;
  final api = DeliveryApi();
  List<Delivery> _orders = [];
  List<Delivery> get orders => List.unmodifiable(_orders);
  bool cacheFailed = false;
  bool busy = false;
  String? error;
  Future<void> refresh() async {
    if (busy) return;
    busy = true;
    error = null;
    notifyListeners();
    try {
      _orders = await api.load();
      try {
        cacheFailed = !await prefs.setString(
          'orders',
          jsonEncode(_orders.map((e) => e.toJson()).toList()),
        );
      } catch (_) {
        cacheFailed = true;
      }
    } catch (e) {
      error = e.toString();
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<bool> send(String path, Map<String, dynamic> data) async {
    if (busy) return false;
    busy = true;
    error = null;
    notifyListeners();
    try {
      await api.request(path, data);
    } catch (e) {
      error = e.toString();
      busy = false;
      notifyListeners();
      return false;
    }
    busy = false;
    await refresh();
    return true;
  }
}
