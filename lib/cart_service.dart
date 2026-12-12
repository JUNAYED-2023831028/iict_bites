import 'package:flutter/foundation.dart';
import 'app_config.dart';

class CartService extends ChangeNotifier {
  static final CartService instance = CartService._();
  CartService._();

  final Map<String, Map<String, dynamic>> items = {};
  bool preorder = false;

  String get dateKey => preorder ? AppDate.tomorrow() : AppDate.today();

  void setPreorder(bool value) {
    if (preorder == value) return;
    preorder = value;
    items.clear();
    notifyListeners();
  }

  int qtyOf(String id) => (items[id]?['qty'] as int?) ?? 0;

  void add(String id, String name, int price) {
    if (items.containsKey(id)) {
      items[id]!['qty'] = qtyOf(id) + 1;
    } else {
      items[id] = {'name': name, 'price': price, 'qty': 1};
    }
    notifyListeners();
  }

  void remove(String id) {
    if (!items.containsKey(id)) return;
    if (qtyOf(id) > 1) {
      items[id]!['qty'] = qtyOf(id) - 1;
    } else {
      items.remove(id);
    }
    notifyListeners();
  }

  int get totalItems => items.values.fold(0, (sum, i) => sum + (i['qty'] as int));

  int get totalPrice => items.values.fold(0, (sum, i) => sum + (i['price'] as int) * (i['qty'] as int));

  void clear() {
    items.clear();
    notifyListeners();
  }
}