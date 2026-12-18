import 'package:flutter/foundation.dart';

import '../models/product.dart';
import '../services/local_cache.dart';
import '../services/product_api.dart';

enum LoadState { loading, success, error }

class Catalog extends ChangeNotifier {
  Catalog(this._api, this._cache) : _items = List.unmodifiable(_cache.catalog);

  final ProductApi _api;
  final LocalCache _cache;
  List<Product> _items;
  bool _busy = false;
  bool _disposed = false;
  LoadState _state = LoadState.loading;
  String _message = '';
  bool _cacheFailed = false;

  List<Product> get items => _items;
  LoadState get state => _state;
  String get message => _message;
  bool get cacheFailed => _cacheFailed;

  Product? find(int id) {
    for (final product in _items) {
      if (product.id == id) return product;
    }
    return null;
  }

  Future<void> load() async {
    if (_busy || _disposed) return;
    _busy = true;
    _state = LoadState.loading;
    _message = '';
    notifyListeners();
    try {
      final fresh = await _api.fetchProducts();
      if (_disposed) return;
      _items = fresh;
      _state = LoadState.success;
      try {
        _cacheFailed = !await _cache.saveCatalog(fresh);
      } catch (_) {
        _cacheFailed = true;
      }
    } on ApiException catch (error) {
      _state = LoadState.error;
      _message = error.message;
    } catch (_) {
      _state = LoadState.error;
      _message = 'Could not reach the store. Please try again.';
    } finally {
      _busy = false;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _api.client.close();
    super.dispose();
  }
}
