import 'package:flutter/foundation.dart';

import '../models/cart_line.dart';
import '../models/product.dart';
import '../services/local_cache.dart';

class KitStore extends ChangeNotifier {
  KitStore(this._cache)
    : _dark = _cache.isDark,
      _budget = _cache.budget,
      _lines = {for (final line in _cache.cart) line.product.id: line};

  final LocalCache _cache;
  final Map<int, CartLine> _lines;
  bool _dark;
  int _budget;
  bool _disposed = false;
  int _pending = 0;
  final _failed = <String>{};
  Future<void> _queue = Future.value();

  bool get isDark => _dark;
  int get budget => _budget;
  bool get saving => _pending > 0;
  bool get storageError => !_cache.available || _failed.isNotEmpty;
  Future<void> get saved => _queue;
  List<CartLine> get lines => List.unmodifiable(_lines.values);
  int quantity(int id) => _lines[id]?.quantity ?? 0;
  int get count => _lines.values.fold(0, (sum, line) => sum + line.quantity);
  int get total => _lines.values.fold(0, (sum, line) => sum + line.subtotal);
  int get remaining => budget - total;

  // Queue snapshots in tap order, so an older disk write cannot win a race.
  void _save(String key, Future<bool> Function() write) {
    _pending++;
    notifyListeners();
    _queue = _queue.then((_) async {
      try {
        if (await write()) {
          _failed.remove(key);
        } else {
          _failed.add(key);
        }
      } catch (_) {
        _failed.add(key);
      } finally {
        _pending--;
        if (!_disposed) notifyListeners();
      }
    });
  }

  void changeTheme(bool value) {
    _dark = value;
    _save(LocalCache.themeKey, () => _cache.saveTheme(value));
  }

  void setBudget(int cents) {
    if (cents < 1 || cents > LocalCache.maxBudget) return;
    _budget = cents;
    _save(LocalCache.budgetKey, () => _cache.saveBudget(cents));
  }

  void add(Product product) {
    final old = _lines[product.id];
    final n = old?.quantity ?? 0;
    if (n >= CartLine.maxQuantity) return;
    _lines[product.id] = CartLine(old?.product ?? product, n + 1);
    _saveCart();
  }

  void decrease(int id) {
    final old = _lines[id];
    if (old == null) return;
    if (old.quantity == 1) {
      remove(id);
      return;
    }
    _lines[id] = CartLine(old.product, old.quantity - 1);
    _saveCart();
  }

  void remove(int id) {
    if (_lines.remove(id) != null) _saveCart();
  }

  void _saveCart() {
    final snapshot = lines;
    _save(LocalCache.cartKey, () => _cache.saveCart(snapshot));
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
