import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../data/product_data.dart';
import '../models/product.dart';
import '../services/firestore_service.dart';

const double shippingFee = 50;
const String shippingName = 'AAST Express delivery';
const String discountCode = 'AAST10';
const double discountRate = 0.10;

String egp(double value) => '${value.toStringAsFixed(0)} EGP';

class UserSession {
  static String _name = 'Guest';
  static String _email = '';
  static String _address = '';
  static bool _notifications = true;

  static String get name => _name;
  static String get email => _email;
  static String get address => _address;
  static bool get notifications => _notifications;

  // Setters are used by the profile page. They also save to Firestore.
  static set name(String value) {
    _name = value;
    _save(() => FirestoreService.updateProfile(name: value));
  }

  static set address(String value) {
    _address = value;
    _save(() => FirestoreService.updateProfile(address: value));
  }

  static set notifications(bool value) {
    _notifications = value;
    _save(() => FirestoreService.updateProfile(notifications: value));
  }

  static void signIn(String emailInput, {String? name}) {
    _email = emailInput.trim();
    _name = name?.trim().isNotEmpty == true ? name!.trim() : _nameFromEmail(_email);
  }

  static void signOut() {
    _name = 'Guest';
    _email = '';
    _address = '';
    _notifications = true;
    orderHistory.clear();
  }

  /// Loads profile, cart and orders of the signed-in user from Firestore.
  /// Called by the home page when it opens.
  static Future<void> loadFromFirestore() async {
    if (FirebaseAuth.instance.currentUser == null) return;

    try {
      final profile = await FirestoreService.getUserProfile();
      if (profile != null) {
        final storedName = profile['name'];
        if (storedName is String && storedName.trim().isNotEmpty) {
          _name = storedName.trim();
        }
        final storedAddress = profile['address'];
        if (storedAddress is String) _address = storedAddress;
        final storedNotifications = profile['notifications'];
        if (storedNotifications is bool) _notifications = storedNotifications;
      }
    } catch (e) {
      debugPrint('Could not load profile: $e');
    }

    // The cart needs product data to show names and prices.
    await catalog.ready();
    await cart.loadFromFirestore();
    await _loadOrders();
  }

  static Future<void> _loadOrders() async {
    try {
      final snapshot = await FirestoreService.getOrders().first;
      orderHistory
        ..clear()
        ..addAll(snapshot.docs.map((d) => OrderSummary.fromMap(d.data())));
    } catch (e) {
      debugPrint('Could not load orders: $e');
    }
  }

  static void _save(Future<void> Function() action) {
    if (FirebaseAuth.instance.currentUser == null) return;
    unawaited(action().catchError((Object e) {
      debugPrint('Could not save profile: $e');
    }));
  }

  static String _nameFromEmail(String email) {
    final local = email.split('@').first;
    final parts = local
        .split(RegExp(r'[._\-+]+'))
        .map((p) => p.replaceAll(RegExp(r'[0-9]'), ''))
        .where((p) => p.isNotEmpty)
        .toList();

    if (parts.isEmpty) {
      return 'Student';
    }

    return parts
        .map((p) => p[0].toUpperCase() + p.substring(1).toLowerCase())
        .join(' ');
  }
}

class CartItem {
  final Product product;
  int quantity;

  CartItem(this.product, {this.quantity = 1});

  double get total => product.price * quantity;
}

class OrderSummary {
  final String number;
  final List<CartItem> items;
  final double subtotal;
  final double discount;
  final double shipping;
  final double total;
  final String? code;

  const OrderSummary({
    required this.number,
    required this.items,
    required this.subtotal,
    required this.discount,
    required this.shipping,
    required this.total,
    this.code,
  });

  int get itemCount => items.fold<int>(0, (sum, item) => sum + item.quantity);

  /// Builds an order from a document in the `orders` collection.
  factory OrderSummary.fromMap(Map<String, dynamic> data) {
    double number(String key) => (data[key] as num?)?.toDouble() ?? 0;

    final items = ((data['items'] as List?) ?? const []).map((raw) {
      final item = Map<String, dynamic>.from(raw as Map);
      return CartItem(
        Product(
          id: item['productId'] as String?,
          name: (item['productName'] as String?) ?? '',
          price: (item['price'] as num?)?.toDouble() ?? 0,
          category: (item['category'] as String?) ?? '',
          imagePath: (item['imagePath'] as String?) ?? '',
          description: '',
        ),
        quantity: (item['quantity'] as num?)?.toInt() ?? 1,
      );
    }).toList();

    return OrderSummary(
      number: (data['orderNumber'] as String?) ?? '',
      items: items,
      subtotal: number('subtotal'),
      discount: number('discount'),
      shipping: number('shipping'),
      total: number('total'),
      code: data['discountCode'] as String?,
    );
  }
}

final List<OrderSummary> orderHistory = [];

class Cart extends ChangeNotifier {
  final List<CartItem> _items = [];
  String? _appliedCode;

  List<CartItem> get items => List.unmodifiable(_items);

  String? get appliedCode => _appliedCode;

  bool get isEmpty => _items.isEmpty;

  int get itemCount => _items.fold<int>(0, (sum, item) => sum + item.quantity);

  double get subtotal =>
      _items.fold<double>(0, (sum, item) => sum + item.total);

  double get discount => _appliedCode == null ? 0 : subtotal * discountRate;

  double get shipping => _items.isEmpty ? 0 : shippingFee;

  double get total => subtotal - discount + shipping;

  void add(Product product) {
    final index = _items.indexWhere((i) => i.product.id == product.id);
    if (index >= 0) {
      _items[index].quantity++;
    } else {
      _items.add(CartItem(product));
    }
    _sync(() => FirestoreService.addToCart(product.id));
    notifyListeners();
  }

  void increase(CartItem item) {
    item.quantity++;
    _sync(() => FirestoreService.setCartQuantity(item.product.id, item.quantity));
    notifyListeners();
  }

  void decrease(CartItem item) {
    if (item.quantity > 1) {
      item.quantity--;
      _sync(
        () => FirestoreService.setCartQuantity(item.product.id, item.quantity),
      );
    } else {
      _items.remove(item);
      _sync(() => FirestoreService.setCartQuantity(item.product.id, 0));
    }
    notifyListeners();
  }

  bool applyCode(String input) {
    if (input.trim().toUpperCase() == discountCode) {
      _appliedCode = discountCode;
      _sync(() => FirestoreService.applyDiscountCode(discountCode));
      notifyListeners();
      return true;
    }
    return false;
  }

  void removeCode() {
    _appliedCode = null;
    _sync(() => FirestoreService.applyDiscountCode(null));
    notifyListeners();
  }

  /// Empties the cart on this device only. Used after logout and after an
  /// order is placed (FirestoreService.saveOrder already empties the saved cart).
  void clear() {
    _items.clear();
    _appliedCode = null;
    notifyListeners();
  }

  /// Replaces the local cart with the one saved in Firestore.
  Future<void> loadFromFirestore() async {
    if (FirebaseAuth.instance.currentUser == null) return;

    try {
      final snapshot = await FirestoreService.cartStream().first;
      final data = snapshot.data();

      _items.clear();
      _appliedCode = null;

      if (data != null) {
        final saved = data['items'];
        if (saved is Map) {
          saved.forEach((productId, value) {
            final product = catalog.byId(productId as String);
            final quantity = value is Map ? (value['quantity'] as num?)?.toInt() : null;
            if (product != null && quantity != null && quantity > 0) {
              _items.add(CartItem(product, quantity: quantity));
            }
          });
        }
        final code = data['appliedCode'];
        if (code is String && code.toUpperCase() == discountCode) {
          _appliedCode = discountCode;
        }
      }
      notifyListeners();
    } catch (e) {
      debugPrint('Could not load cart: $e');
    }
  }

  void _sync(Future<void> Function() action) {
    if (FirebaseAuth.instance.currentUser == null) return;
    unawaited(action().catchError((Object e) {
      debugPrint('Cart sync failed: $e');
    }));
  }
}

final Cart cart = Cart();