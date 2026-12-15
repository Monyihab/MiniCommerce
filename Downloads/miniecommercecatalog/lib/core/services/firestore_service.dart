import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../state/app_state.dart';

enum ProductSort { recommended, priceAsc, priceDesc, rating, nameAsc }

/// Same slug used by scripts/seed.js, e.g. "Casual T-Shirt" -> "casual-t-shirt".
String productIdFromName(String name) =>
    name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-').replaceAll(RegExp(r'^-+|-+$'), '');

String categoryIdFromName(String name) => productIdFromName(name);

class FirestoreService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  static String get _uid {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw Exception('No customer is logged in.');
    return user.uid;
  }

  // ---------------------------------------------------------------- users
  static Future<void> saveUserProfile({required User user, required String name}) async {
    await _db.collection('users').doc(user.uid).set({
      'uid': user.uid,
      'name': name,
      'email': user.email,
      'emailVerified': user.emailVerified,
      'notifications': true,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  static Future<void> updateEmailVerification(User user) async {
    await _db.collection('users').doc(user.uid).set({
      'email': user.email,
      'emailVerified': user.emailVerified,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  static Future<void> updateProfile({String? name, String? phone, String? address, bool? notifications}) {
    return _db.collection('users').doc(_uid).set({
      if (name != null) 'name': name,
      if (phone != null) 'phone': phone,
      if (address != null) 'address': address,
      if (notifications != null) 'notifications': notifications,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  static Future<Map<String, dynamic>?> getUserProfile() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;
    final snapshot = await _db.collection('users').doc(user.uid).get();
    return snapshot.data();
  }

  // ----------------------------------------------------------- categories
  static Stream<QuerySnapshot<Map<String, dynamic>>> getCategories() => _db
      .collection('categories')
      .where('isActive', isEqualTo: true)
      .orderBy('sortOrder')
      .snapshots();

  // ------------------------------------------------------------- products
  /// Category + sort. Pass [startAfter] and [limit] for pagination.
  static Query<Map<String, dynamic>> productsQuery({
    String? categoryId, // null = "All"
    ProductSort sort = ProductSort.recommended,
    int limit = 20,
    DocumentSnapshot? startAfter,
  }) {
    Query<Map<String, dynamic>> q =
        _db.collection('products').where('isActive', isEqualTo: true);
    if (categoryId != null) q = q.where('categoryId', isEqualTo: categoryId);

    switch (sort) {
      case ProductSort.recommended:
        q = q.orderBy('ratingCount', descending: true);
      case ProductSort.priceAsc:
        q = q.orderBy('price');
      case ProductSort.priceDesc:
        q = q.orderBy('price', descending: true);
      case ProductSort.rating:
        q = q.orderBy('rating', descending: true);
      case ProductSort.nameAsc:
        q = q.orderBy('nameLower');
    }
    if (startAfter != null) q = q.startAfterDocument(startAfter);
    return q.limit(limit);
  }

  /// Prefix search ("wir" finds "Wireless Headphones"), best rated first.
  static Query<Map<String, dynamic>> searchProducts(String text, {int limit = 20}) => _db
      .collection('products')
      .where('isActive', isEqualTo: true)
      .where('searchKeywords', arrayContains: text.trim().toLowerCase())
      .orderBy('rating', descending: true)
      .limit(limit);

  static Future<DocumentSnapshot<Map<String, dynamic>>> getProduct(String productId) =>
      _db.collection('products').doc(productId).get();

  // ------------------------------------------------------------ favorites
  static String _favId(String productId) => '${_uid}_$productId';

  static Stream<Set<String>> favoriteIds() => _db
      .collection('favorites')
      .where('userId', isEqualTo: _uid)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map((d) => d['productId'] as String).toSet());

  static Future<void> setFavorite(String productId, bool isFavorite) {
    final ref = _db.collection('favorites').doc(_favId(productId));
    return isFavorite
        ? ref.set({
            'userId': _uid,
            'productId': productId,
            'createdAt': FieldValue.serverTimestamp(),
          })
        : ref.delete();
  }

  // ----------------------------------------------------------------- cart
  // carts/{uid} = { userId, items: { productId: {quantity, addedAt} }, appliedCode, updatedAt }
  static DocumentReference<Map<String, dynamic>> get _cartRef =>
      _db.collection('carts').doc(_uid);

  static Stream<DocumentSnapshot<Map<String, dynamic>>> cartStream() => _cartRef.snapshots();

  static Future<void> addToCart(String productId, {int quantity = 1}) {
    return _cartRef.set({
      'userId': _uid,
      'items': {
        productId: {
          'quantity': FieldValue.increment(quantity),
          'addedAt': FieldValue.serverTimestamp(),
        },
      },
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  static Future<void> setCartQuantity(String productId, int quantity) {
    return _cartRef.update({
      if (quantity <= 0)
        'items.$productId': FieldValue.delete()
      else
        'items.$productId.quantity': quantity,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> applyDiscountCode(String? code) => _cartRef.set({
        'userId': _uid,
        'appliedCode': code,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

  static Future<void> clearCart() => _cartRef.set({
        'userId': _uid,
        'items': {},
        'appliedCode': null,
        'updatedAt': FieldValue.serverTimestamp(),
      });

  // --------------------------------------------------------------- orders
  /// Saves the order and empties the cart in one atomic batch.
  static Future<void> saveOrder(OrderSummary order, {String? shippingAddress}) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || !user.emailVerified) {
      throw Exception('You must be logged in with a verified email.');
    }

    final batch = _db.batch();
    batch.set(_db.collection('orders').doc(order.number), {
      'orderNumber': order.number,
      'userId': user.uid,
      'customerEmail': user.email,
      'items': order.items.map((item) => {
            'productId': productIdFromName(item.product.name),
            'productName': item.product.name,
            'category': item.product.category,
            'imagePath': item.product.imagePath,
            'price': item.product.price,
            'quantity': item.quantity,
            'total': item.total,
          }).toList(),
      'subtotal': order.subtotal,
      'discount': order.discount,
      'shipping': order.shipping,
      'total': order.total,
      'discountCode': order.code,
      'shippingAddress': shippingAddress,
      'status': 'Placed',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    batch.set(_cartRef, {
      'userId': user.uid,
      'items': {},
      'appliedCode': null,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
  }

  static Stream<QuerySnapshot<Map<String, dynamic>>> getOrders({int limit = 20}) => _db
      .collection('orders')
      .where('userId', isEqualTo: _uid)
      .orderBy('createdAt', descending: true)
      .limit(limit)
      .snapshots();

  static Query<Map<String, dynamic>> getOrdersByStatus(String status) => _db
      .collection('orders')
      .where('userId', isEqualTo: _uid)
      .where('status', isEqualTo: status)
      .orderBy('createdAt', descending: true);

  static Future<void> cancelOrder(String orderNumber) =>
      _db.collection('orders').doc(orderNumber).update({
        'status': 'Cancelled',
        'updatedAt': FieldValue.serverTimestamp(),
      });
}