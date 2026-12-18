import 'dart:convert';

import '../services/device_preferences.dart';

import '../models/cart_line.dart';
import '../models/product.dart';

class LocalCache {
  LocalCache(this._prefs);

  final DevicePreferences? _prefs;
  static const themeKey = 'app_theme_dark_mode';
  static const cartKey = 'kit_cart_v1';
  static const catalogKey = 'kit_catalog_v1';
  static const budgetKey = 'kit_limit_cents';
  static const defaultBudget = 25000;
  static const maxBudget = 99999999;

  bool get available => _prefs != null;
  bool get isDark => _prefs?.get(themeKey) == true;
  int get budget {
    final value = _prefs?.get(budgetKey);
    return value is int && value > 0 && value <= maxBudget
        ? value
        : defaultBudget;
  }

  List<T> _decode<T>(String key, T Function(Map<String, dynamic>) fromJson) {
    final raw = _prefs?.get(key);
    if (raw is! String) return [];
    final result = <T>[];
    try {
      final rows = jsonDecode(raw);
      if (rows is! List) return [];
      for (final row in rows.whereType<Map<String, dynamic>>()) {
        try {
          result.add(fromJson(row));
        } on FormatException {
          continue;
        }
      }
    } on FormatException {
      return [];
    }
    return result;
  }

  List<CartLine> get cart => _decode(cartKey, CartLine.fromJson);
  List<Product> get catalog => _decode(catalogKey, Product.fromJson);

  Future<bool> saveTheme(bool value) async =>
      await _prefs?.setBool(themeKey, value) ?? false;
  Future<bool> saveBudget(int cents) async =>
      await _prefs?.setInt(budgetKey, cents) ?? false;
  Future<bool> saveCart(List<CartLine> rows) async =>
      await _prefs?.setString(cartKey, jsonEncode(rows)) ?? false;
  Future<bool> saveCatalog(List<Product> rows) async =>
      await _prefs?.setString(catalogKey, jsonEncode(rows)) ?? false;
}
