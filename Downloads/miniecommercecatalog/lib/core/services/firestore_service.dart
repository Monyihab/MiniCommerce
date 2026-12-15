
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../state/app_state.dart';

class FirestoreService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  static Future<void> saveUserProfile({
    required User user,
    required String name,
  }) async {
    await _db.collection('users').doc(user.uid).set({
      'uid': user.uid,
      'name': name,
      'email': user.email,
      'emailVerified': user.emailVerified,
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

  static Future<void> saveOrder(OrderSummary order) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null || !user.emailVerified) {
      throw Exception('You must be logged in with a verified email.');
    }

    final orderData = {
      'orderNumber': order.number,
      'userId': user.uid,
      'customerEmail': user.email,
      'items': order.items.map((item) {
        return {
          'productName': item.product.name,
          'category': item.product.category,
          'price': item.product.price,
          'quantity': item.quantity,
          'total': item.total,
        };
      }).toList(),
      'subtotal': order.subtotal,
      'discount': order.discount,
      'shipping': order.shipping,
      'total': order.total,
      'discountCode': order.code,
      'status': 'Placed',
      'createdAt': FieldValue.serverTimestamp(),
    };

    await _db
        .collection('users')
        .doc(user.uid)
        .collection('orders')
        .doc(order.number)
        .set(orderData);
  }

  static Stream<QuerySnapshot<Map<String, dynamic>>> getOrders() {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('No customer is logged in.');
    }

    return _db
        .collection('users')
        .doc(user.uid)
        .collection('orders')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  static Future<Map<String, dynamic>?> getUserProfile() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return null;

    final snapshot =
        await _db.collection('users').doc(user.uid).get();

    return snapshot.data();
  }
}
