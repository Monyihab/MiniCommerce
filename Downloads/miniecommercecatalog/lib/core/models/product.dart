class Product {
  final String name;
  final double price;
  final String category;
  final String imagePath;
  final String description;

  /// Firestore document id. If not given it is built from the name
  /// ("Casual T-Shirt" -> "casual-t-shirt"), the same way scripts/seed.js does.
  final String? _id;
  final double rating;
  final int ratingCount;
  final int stock;

  const Product({
    required this.name,
    required this.price,
    required this.category,
    required this.imagePath,
    required this.description,
    String? id,
    this.rating = 4.5,
    this.ratingCount = 100,
    this.stock = 0,
  }) : _id = id;

  String get id => _id ?? _slug(name);

  /// Builds a product from a document in the `products` collection.
  factory Product.fromMap(String id, Map<String, dynamic> data) {
    return Product(
      id: id,
      name: (data['name'] as String?) ?? '',
      price: (data['price'] as num?)?.toDouble() ?? 0,
      category: (data['categoryName'] as String?) ??
          (data['categoryId'] as String?) ??
          '',
      imagePath: (data['imagePath'] as String?) ?? '',
      description: (data['description'] as String?) ?? '',
      rating: (data['rating'] as num?)?.toDouble() ?? 4.5,
      ratingCount: (data['ratingCount'] as num?)?.toInt() ?? 0,
      stock: (data['stock'] as num?)?.toInt() ?? 0,
    );
  }

  static String _slug(String text) => text
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
}
