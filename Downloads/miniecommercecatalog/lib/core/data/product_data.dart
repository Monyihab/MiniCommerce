import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import '../models/product.dart';
import '../services/firestore_service.dart';

// ---------------------------------------------------------------------------
// Offline fallback data. It is shown until Firestore answers (or if it fails),
// and matches what scripts/seed.js writes to the database.
// ---------------------------------------------------------------------------

const Product headphones = Product(
  name: 'Wireless Headphones',
  price: 1200,
  category: 'Electronics',
  imagePath: 'assets/Headphones.png',
  description:
      'Comfortable wireless headphones with clear sound. '
      'Perfect for listening to music and enjoying your favorite videos.',
  rating: 4.8,
  ratingCount: 1200,
);

const Product smartWatch = Product(
  name: 'Smart Watch',
  price: 1800,
  category: 'Electronics',
  imagePath: 'assets/SmartWatch.png',
  description:
      'A stylish smartwatch for everyday use. '
      'Its modern design makes it a great accessory.',
  rating: 4.7,
  ratingCount: 856,
);

const Product casualShirt = Product(
  name: 'Casual T-Shirt',
  price: 450,
  category: 'Clothing',
  imagePath: 'assets/CasualShirt.png',
  description:
      'A comfortable T-shirt for casual outfits. '
      'An excellent choice for everyday wear.',
  rating: 4.5,
  ratingCount: 640,
);

const Product runningShoes = Product(
  name: 'Running Shoes',
  price: 1500,
  category: 'Clothing',
  imagePath: 'assets/RunningShoes.png',
  description:
      'Lightweight shoes for running and walking. '
      'Designed for comfortable everyday movement.',
  rating: 4.6,
  ratingCount: 932,
);

const Product coffeeMug = Product(
  name: 'Coffee Mug',
  price: 180,
  category: 'Accessories',
  imagePath: 'assets/CoffeMug.png',
  description:
      'A simple mug for your favorite hot drinks. '
      'Enjoy your coffee or tea at home or at work.',
  rating: 4.4,
  ratingCount: 310,
);

const Product travelBackpack = Product(
  name: 'Travel Backpack',
  price: 850,
  category: 'Accessories',
  imagePath: 'assets/TravelBackpack.png',
  description:
      'A practical backpack for school and travel. '
      'Carry your everyday essentials conveniently.',
  rating: 4.7,
  ratingCount: 578,
);

const int productCount = 6;

Product productAt(int index) {
  switch (index) {
    case 0:
      return headphones;
    case 1:
      return smartWatch;
    case 2:
      return casualShirt;
    case 3:
      return runningShoes;
    case 4:
      return coffeeMug;
    default:
      return travelBackpack;
  }
}

// ---------------------------------------------------------------------------
// Live catalog (products + categories from Firestore)
// ---------------------------------------------------------------------------

class CategoryInfo {
  final String id;
  final String name;
  final String icon; // icon name stored in Firestore, e.g. "devices"
  final String imagePath;

  const CategoryInfo(this.id, this.name, this.icon, this.imagePath);

  factory CategoryInfo.fromMap(String id, Map<String, dynamic> data) {
    return CategoryInfo(
      id,
      (data['name'] as String?) ?? id,
      (data['icon'] as String?) ?? '',
      (data['imagePath'] as String?) ?? '',
    );
  }
}

const List<CategoryInfo> _fallbackCategories = [
  CategoryInfo('electronics', 'Electronics', 'devices', 'assets/Electronics.png'),
  CategoryInfo('clothing', 'Clothing', 'checkroom', 'assets/Fashion.png'),
  CategoryInfo('accessories', 'Accessories', 'backpack', 'assets/Accessories.png'),
];

class ProductCatalog extends ChangeNotifier {
  List<Product> _products = List<Product>.generate(productCount, productAt);
  List<CategoryInfo> _categories = _fallbackCategories;
  bool _live = false;

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _productsSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _categoriesSub;
  final Completer<void> _firstLoad = Completer<void>();

  List<Product> get products => _products;
  List<CategoryInfo> get categories => _categories;

  /// True once real data from Firestore has been received.
  bool get isLive => _live;

  /// Starts listening to Firestore. Safe to call many times.
  void start() {
    if (_productsSub != null) return;

    // One query for the whole (small) catalog: isActive == true,
    // ordered by ratingCount desc (uses the composite index we deployed).
    _productsSub = FirestoreService.productsQuery(limit: 100).snapshots().listen(
      (snap) {
        final list =
            snap.docs.map((d) => Product.fromMap(d.id, d.data())).toList();
        if (list.isNotEmpty) {
          _products = list;
          _live = true;
          notifyListeners();
        }
        if (!_firstLoad.isCompleted) _firstLoad.complete();
      },
      onError: (Object error) {
        debugPrint('Products listener failed: $error');
        if (!_firstLoad.isCompleted) _firstLoad.complete();
      },
    );

    _categoriesSub = FirestoreService.getCategories().listen(
      (snap) {
        final list =
            snap.docs.map((d) => CategoryInfo.fromMap(d.id, d.data())).toList();
        if (list.isNotEmpty) {
          _categories = list;
          notifyListeners();
        }
      },
      onError: (Object error) =>
          debugPrint('Categories listener failed: $error'),
    );
  }

  /// Completes after the first answer from Firestore (max 6 seconds).
  Future<void> ready() => _firstLoad.future.timeout(
        const Duration(seconds: 6),
        onTimeout: () {},
      );

  Product? byId(String id) {
    for (final product in _products) {
      if (product.id == id) return product;
    }
    return null;
  }

  @override
  void dispose() {
    _productsSub?.cancel();
    _categoriesSub?.cancel();
    super.dispose();
  }
}

final ProductCatalog catalog = ProductCatalog();