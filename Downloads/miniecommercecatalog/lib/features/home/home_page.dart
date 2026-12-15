import 'dart:async';
import 'dart:ui' show PointerDeviceKind;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../core/models/product.dart';
import '../../core/data/product_data.dart';
import '../../core/services/firestore_service.dart';
import '../../core/state/app_state.dart';
import '../../core/widgets/product_image.dart';
import '../product/details_page.dart';
import '../cart/checkout_page.dart';
import '../profile/profile_page.dart';
import '../../core/widgets/glass_scrollbar.dart';
import '../../core/widgets/app_snackbar.dart';

const Color _pink = Color(0xFF267A45);
const Color _deepRed = Color(0xFF123D28);
const Color _pageBackground = Color(0xFFF4F8F2);
const Color _softGreen = Color(0xFFE2F0E2);
const Color _mutedGreen = Color(0xFF718078);
const double _maximumPrice = 2500;

BoxDecoration _glass({double radius = 24, double alpha = 0.94}) {
  return BoxDecoration(
    borderRadius: BorderRadius.circular(radius),
    color: Colors.white.withValues(alpha: alpha),
    border: Border.all(color: const Color(0xFF267A45).withValues(alpha: 0.12)),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.06),
        blurRadius: 18,
        offset: const Offset(0, 8),
      ),
    ],
  );
}

class _Category {
  final String label;
  final IconData icon;
  final String? asset;

  const _Category(this.label, this.icon, [this.asset]);
}

// Maps the icon name stored in Firestore (categories.icon) to a Flutter icon.
IconData _iconForCategory(String name) {
  switch (name) {
    case 'devices':
      return Icons.devices;
    case 'checkroom':
      return Icons.checkroom;
    case 'backpack':
      return Icons.backpack;
    default:
      return Icons.category_outlined;
  }
}

class _Promo {
  final String badge;
  final String big;
  final String sub;
  final Product product;

  const _Promo(this.badge, this.big, this.sub, this.product);
}

const List<_Promo> _promos = [
  _Promo('SPECIAL OFFER', '30% OFF', 'On Smart Watches', smartWatch),
  _Promo('HOT DEAL', '30% OFF', 'On Wireless Headphones', headphones),
  _Promo('FLASH SALE', '30% OFF', 'On Running Shoes', runningShoes),
  _Promo('BEST SELLER', '30% OFF', 'On Travel Backpacks', travelBackpack),
];

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final ScrollController _scrollController = ScrollController();
  final PageController _pageController = PageController();
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  final GlobalKey _categoriesKey = GlobalKey();
  final GlobalKey _productsKey = GlobalKey();
  final Set<String> _favorites = {}; // product ids, saved in Firestore
  StreamSubscription<Set<String>>? _favoritesSub;

  Timer? _timer;

  int _bannerIndex = 0;
  int _categoryIndex = 0;
  int _navIndex = 0;
  int _sort = 0;

  bool _favoritesOnly = false;
  bool _showSuggestions = false;

  String _query = '';

  double _minPrice = 0;
  double _maxPrice = _maximumPrice;
  double _minRating = 0;

  List<String> _recentSearches = [];

  static const List<String> _sortOptions = [
    'Recommended',
    'Price: Low to High',
    'Price: High to Low',
    'Highest Rated',
    'Name: A to Z',
  ];

  @override
  void initState() {
    super.initState();

    // Firestore: products, categories, favorites, profile, cart and orders.
    catalog.addListener(_onCatalogChanged);
    catalog.start();
    _listenToFavorites();
    UserSession.loadFromFirestore().then((_) {
      if (mounted) setState(() {});
    });

    _searchFocusNode.addListener(() {
      if (mounted) {
        setState(() {
          _showSuggestions = _searchFocusNode.hasFocus;
        });
      }
    });

    _timer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!_pageController.hasClients) return;

      final next = (_bannerIndex + 1) % _promos.length;

      _pageController.animateToPage(
        next,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void dispose() {
    catalog.removeListener(_onCatalogChanged);
    _favoritesSub?.cancel();
    _timer?.cancel();
    _scrollController.dispose();
    _pageController.dispose();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  String get _greeting {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  String get _firstName =>
      UserSession.name.isEmpty ? 'there' : UserSession.name.split(' ').first;

  String get _productsTitle {
    if (_favoritesOnly) return 'Favorites';
    if (_query.trim().isNotEmpty) return 'Search Results';
    if (_categoryIndex != 0) return _categories[_categoryIndex].label;
    return 'Featured Products';
  }

  void _onCatalogChanged() {
    if (!mounted) return;
    setState(() {
      // Keep the selected category valid if the list of categories changed.
      if (_categoryIndex >= _categories.length) _categoryIndex = 0;
    });
  }

  void _listenToFavorites() {
    try {
      _favoritesSub = FirestoreService.favoriteIds().listen(
        (ids) {
          if (!mounted) return;
          setState(() {
            _favorites
              ..clear()
              ..addAll(ids);
          });
        },
        onError: (Object error) => debugPrint('Favorites listener failed: $error'),
      );
    } catch (e) {
      debugPrint('Favorites not available: $e');
    }
  }

  // Categories come from Firestore (with a built-in fallback).
  List<_Category> get _categories => [
        const _Category('All', Icons.apps_rounded),
        ...catalog.categories.map(
          (c) => _Category(
            c.name,
            _iconForCategory(c.icon),
            c.imagePath.isEmpty ? null : c.imagePath,
          ),
        ),
      ];

  double _productRating(Product product) => product.rating;

  List<String> _ratingFor(Product product) {
    final count = product.ratingCount;
    final shortCount =
        count >= 1000 ? '${(count / 1000).toStringAsFixed(1)}k' : '$count';
    return [product.rating.toStringAsFixed(1), shortCount];
  }

  List<Product> get _allProducts => catalog.products;

  List<Product> get _visibleProducts {
    var list = _allProducts;

    if (_favoritesOnly) {
      list = list.where((p) => _favorites.contains(p.id)).toList();
    }

    if (_categoryIndex != 0) {
      final label = _categories[_categoryIndex].label;
      list = list.where((p) => p.category == label).toList();
    }

    final q = _query.trim().toLowerCase();

    if (q.isNotEmpty) {
      list = list.where((p) {
        return p.name.toLowerCase().contains(q) ||
            p.category.toLowerCase().contains(q);
      }).toList();
    }

    list = list.where((p) {
      final price = p.price.toDouble();
      final rating = _productRating(p);
      return price >= _minPrice && price <= _maxPrice && rating >= _minRating;
    }).toList();

    switch (_sort) {
      case 1:
        list.sort((a, b) => a.price.compareTo(b.price));
        break;
      case 2:
        list.sort((a, b) => b.price.compareTo(a.price));
        break;
      case 3:
        list.sort((a, b) => _productRating(b).compareTo(_productRating(a)));
        break;
      case 4:
        list.sort(
          (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        );
        break;
    }

    return list;
  }

  List<Product> get _suggestedProducts {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return [];

    return _allProducts
        .where((p) {
          return p.name.toLowerCase().contains(q) ||
              p.category.toLowerCase().contains(q);
        })
        .take(4)
        .toList();
  }

  int get _activeFilterCount {
    int count = 0;
    if (_categoryIndex != 0) count++;
    if (_minPrice > 0) count++;
    if (_maxPrice < _maximumPrice) count++;
    if (_minRating > 0) count++;
    return count;
  }

  void _recordSearch(String value) {
    final search = value.trim();
    if (search.isEmpty) return;

    setState(() {
      _recentSearches.removeWhere(
        (item) => item.toLowerCase() == search.toLowerCase(),
      );

      _recentSearches.insert(0, search);

      if (_recentSearches.length > 5) {
        _recentSearches = _recentSearches.sublist(0, 5);
      }

      _query = search;
      _searchController.text = search;
      _showSuggestions = false;
    });

    _searchFocusNode.unfocus();
  }

  void _selectSuggestion(Product product) {
    _recordSearch(product.name);
  }

  void _clearSearch() {
    setState(() {
      _query = '';
      _searchController.clear();
    });

    _searchFocusNode.requestFocus();
  }

  void _removeRecentSearch(String value) {
    setState(() {
      _recentSearches.remove(value);
    });
  }

  void _clearRecentSearches() {
    setState(() {
      _recentSearches.clear();
    });
  }

  void openDetails(Product product) {
    _searchFocusNode.unfocus();

    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => DetailsPage(product: product)),
    );
  }

  void _openCart() {
    _searchFocusNode.unfocus();

    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const CheckoutPage()),
    );
  }

  void _openProfile() {
    _searchFocusNode.unfocus();

    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const ProfilePage()),
    );
  }

  Future<void> _toggleFavorite(Product product) async {
    final makeFavorite = !_favorites.contains(product.id);

    setState(() {
      if (makeFavorite) {
        _favorites.add(product.id);
      } else {
        _favorites.remove(product.id);
      }
    });

    try {
      await FirestoreService.setFavorite(product.id, makeFavorite);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        if (makeFavorite) {
          _favorites.remove(product.id);
        } else {
          _favorites.add(product.id);
        }
      });
      showAppSnack(
        context,
        'Could not update your favorites. Please try again.',
        icon: Icons.error_outline,
      );
    }
  }

  void _addToCart(Product product) {
    cart.add(product);

    showAppSnack(
      context,
      '${product.name} added to cart',
      icon: Icons.shopping_cart_outlined,
      actionLabel: 'VIEW CART',
      onAction: _openCart,
    );
  }

  void _scrollTo(GlobalKey key) {
    final ctx = key.currentContext;
    if (ctx == null) return;

    Scrollable.ensureVisible(
      ctx,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOut,
    );
  }

  void _onNavTap(int index) {
    _searchFocusNode.unfocus();

    switch (index) {
      case 0:
        setState(() {
          _navIndex = 0;
          _favoritesOnly = false;
          _categoryIndex = 0;
          _sort = 0;
          _minPrice = 0;
          _maxPrice = _maximumPrice;
          _minRating = 0;
          _query = '';
          _searchController.clear();
        });

        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            0,
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeOut,
          );
        }
        break;

      case 1:
        setState(() {
          _navIndex = 1;
          _favoritesOnly = false;
        });

        WidgetsBinding.instance.addPostFrameCallback((_) {
          _scrollTo(_categoriesKey);
        });
        break;

      case 2:
        setState(() {
          _navIndex = 2;
          _favoritesOnly = true;
          _categoryIndex = 0;
        });

        WidgetsBinding.instance.addPostFrameCallback((_) {
          _scrollTo(_productsKey);
        });
        break;

      case 3:
        _openCart();
        break;

      case 4:
        _openProfile();
        break;
    }
  }

  void _resetFilters() {
    setState(() {
      _navIndex = 0;
      _favoritesOnly = false;
      _categoryIndex = 0;
      _sort = 0;
      _minPrice = 0;
      _maxPrice = _maximumPrice;
      _minRating = 0;
      _query = '';
      _searchController.clear();
    });
  }

  void _showNotifications() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: _pageBackground,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: const BoxDecoration(
                    color: _softGreen,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.notifications_active_rounded,
                    color: _pink,
                    size: 32,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Notifications',
                  style: TextStyle(
                    color: _deepRed,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  "You're all caught up! We'll let you know when there's something new.",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _mutedGreen,
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _pink,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Text('Got it'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _circleButton({
    required IconData icon,
    required VoidCallback onTap,
    String? tooltip,
    int badge = 0,
  }) {
    return Tooltip(
      message: tooltip ?? '',
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white,
            border: Border.all(color: _pink.withValues(alpha: 0.12)),
          ),
          child: Center(
            child: Badge(
              isLabelVisible: badge > 0,
              backgroundColor: _deepRed,
              textColor: Colors.white,
              label: Text('$badge'),
              child: Icon(icon, color: _pink, size: 24),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final initial = UserSession.name.isEmpty
        ? '?'
        : UserSession.name[0].toUpperCase();

    return Row(
      children: [
        InkWell(
          onTap: _openProfile,
          borderRadius: BorderRadius.circular(30),
          child: Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                colors: [Color(0xFF267A45), Color(0xFF9BCBA2)],
              ),
              boxShadow: [
                BoxShadow(
                  color: _pink.withValues(alpha: 0.18),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: CircleAvatar(
              radius: 25,
              backgroundColor: _softGreen,
              child: Text(
                initial,
                style: const TextStyle(
                  color: _deepRed,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _greeting,
                style: const TextStyle(color: _mutedGreen, fontSize: 13),
              ),
              const SizedBox(height: 3),
              Text(
                'Hello $_firstName!',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _deepRed,
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
        _circleButton(
          icon: Icons.notifications_none_rounded,
          tooltip: 'Notifications',
          onTap: _showNotifications,
        ),
        const SizedBox(width: 8),
        _circleButton(
          icon: Icons.favorite,
          tooltip: 'Favorites',
          onTap: () => _onNavTap(2),
        ),
        const SizedBox(width: 8),
        ListenableBuilder(
          listenable: cart,
          builder: (context, _) {
            return _circleButton(
              icon: Icons.shopping_cart_outlined,
              tooltip: 'Cart',
              badge: cart.itemCount,
              onTap: _openCart,
            );
          },
        ),
      ],
    );
  }

  Widget _buildDeliveryInfo() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
      decoration: BoxDecoration(
        color: _softGreen.withValues(alpha: 0.75),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _pink.withValues(alpha: 0.12)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.local_shipping_outlined,
              color: _pink,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'SHOP WITH EASE',
                  style: TextStyle(
                    color: _mutedGreen,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'Find your next favorite thing',
                  style: TextStyle(
                    color: _deepRed,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.eco_outlined, color: _pink, size: 23),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 6, 8, 6),
      decoration: _glass(radius: 28),
      child: Row(
        children: [
          const Icon(Icons.search, color: _pink),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _searchController,
              focusNode: _searchFocusNode,
              textInputAction: TextInputAction.search,
              onChanged: (value) {
                setState(() {
                  _query = value;
                });
              },
              onSubmitted: _recordSearch,
              style: const TextStyle(color: _deepRed, fontSize: 15),
              cursorColor: _pink,
              decoration: const InputDecoration(
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                hintText: 'Search products...',
                hintStyle: TextStyle(color: _mutedGreen),
              ),
            ),
          ),
          if (_query.isNotEmpty)
            IconButton(
              tooltip: 'Clear search',
              icon: const Icon(Icons.close, color: _mutedGreen),
              onPressed: _clearSearch,
            ),
          InkWell(
            onTap: _showFilterSheet,
            customBorder: const CircleBorder(),
            child: Container(
              width: 42,
              height: 42,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: _softGreen,
              ),
              child: Center(
                child: Badge(
                  isLabelVisible: _activeFilterCount > 0,
                  backgroundColor: _deepRed,
                  label: Text('$_activeFilterCount'),
                  child: const Icon(Icons.tune_rounded, color: _deepRed),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchSuggestions() {
    if (!_showSuggestions) return const SizedBox.shrink();

    final suggestions = _suggestedProducts;
    final showRecent = _query.trim().isEmpty && _recentSearches.isNotEmpty;

    if (_query.trim().isNotEmpty && suggestions.isEmpty) {
      return const SizedBox.shrink();
    }

    if (!showRecent && suggestions.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: _glass(radius: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showRecent) ...[
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Recent Searches',
                    style: TextStyle(
                      color: _deepRed,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: _clearRecentSearches,
                  child: const Text(
                    'Clear all',
                    style: TextStyle(color: _pink),
                  ),
                ),
              ],
            ),
            ..._recentSearches.map((item) {
              return ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.history, color: _mutedGreen),
                title: Text(item, style: const TextStyle(color: _deepRed)),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Search again',
                      icon: const Icon(
                        Icons.north_west,
                        size: 17,
                        color: _mutedGreen,
                      ),
                      onPressed: () => _recordSearch(item),
                    ),
                    IconButton(
                      tooltip: 'Remove search',
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: _mutedGreen,
                      ),
                      onPressed: () => _removeRecentSearch(item),
                    ),
                  ],
                ),
                onTap: () => _recordSearch(item),
              );
            }),
          ],
          if (suggestions.isNotEmpty) ...[
            const Padding(
              padding: EdgeInsets.only(bottom: 8, top: 4),
              child: Text(
                'Suggested Products',
                style: TextStyle(color: _deepRed, fontWeight: FontWeight.bold),
              ),
            ),
            ...suggestions.map((product) {
              return ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.shopping_bag_outlined, color: _pink),
                title: Text(
                  product.name,
                  style: const TextStyle(
                    color: _deepRed,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  product.category,
                  style: const TextStyle(color: _mutedGreen),
                ),
                trailing: const Icon(
                  Icons.north_west,
                  size: 17,
                  color: _mutedGreen,
                ),
                onTap: () => _selectSuggestion(product),
              );
            }),
          ],
        ],
      ),
    );
  }

  Widget _buildActiveFilterChips() {
    final chips = <Widget>[];

    if (_categoryIndex != 0) {
      chips.add(
        _filterChip(_categories[_categoryIndex].label, () {
          setState(() {
            _categoryIndex = 0;
          });
        }),
      );
    }

    if (_minPrice > 0 || _maxPrice < _maximumPrice) {
      chips.add(
        _filterChip('${_minPrice.round()} - ${_maxPrice.round()} EGP', () {
          setState(() {
            _minPrice = 0;
            _maxPrice = _maximumPrice;
          });
        }),
      );
    }

    if (_minRating > 0) {
      chips.add(
        _filterChip('${_minRating.toStringAsFixed(1)}+ Stars', () {
          setState(() {
            _minRating = 0;
          });
        }),
      );
    }

    if (chips.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Wrap(spacing: 8, runSpacing: 8, children: chips),
    );
  }

  Widget _filterChip(String label, VoidCallback onRemove) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: _softGreen,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _pink.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: _deepRed,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 5),
          InkWell(
            onTap: onRemove,
            child: const Icon(Icons.close, size: 15, color: _deepRed),
          ),
        ],
      ),
    );
  }

  void _showFilterSheet() {
    double tempMinPrice = _minPrice;
    double tempMaxPrice = _maxPrice;
    double tempRating = _minRating;
    int tempCategory = _categoryIndex;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, sheetSetState) {
            return Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.85,
              ),
              decoration: const BoxDecoration(
                color: _pageBackground,
                borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
              ),
              child: SafeArea(
                top: false,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(22, 16, 22, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 42,
                          height: 5,
                          decoration: BoxDecoration(
                            color: _mutedGreen.withValues(alpha: 0.3),
                            borderRadius: BorderRadius.circular(5),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Filters',
                              style: TextStyle(
                                color: _deepRed,
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              sheetSetState(() {
                                tempMinPrice = 0;
                                tempMaxPrice = _maximumPrice;
                                tempRating = 0;
                                tempCategory = 0;
                              });
                            },
                            child: const Text(
                              'Reset',
                              style: TextStyle(
                                color: _pink,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),
                      const Text(
                        'Category',
                        style: TextStyle(
                          color: _deepRed,
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: List.generate(_categories.length, (i) {
                          final selected = tempCategory == i;

                          return ChoiceChip(
                            label: Text(_categories[i].label),
                            selected: selected,
                            onSelected: (_) {
                              sheetSetState(() {
                                tempCategory = i;
                              });
                            },
                            selectedColor: _softGreen,
                            backgroundColor: Colors.white,
                            labelStyle: TextStyle(
                              color: _deepRed,
                              fontWeight: selected
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                            side: BorderSide(
                              color: selected
                                  ? _pink
                                  : _pink.withValues(alpha: 0.15),
                            ),
                          );
                        }),
                      ),
                      const SizedBox(height: 26),
                      const Text(
                        'Price Range',
                        style: TextStyle(
                          color: _deepRed,
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${tempMinPrice.round()} EGP',
                            style: const TextStyle(
                              color: _pink,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            '${tempMaxPrice.round()} EGP',
                            style: const TextStyle(
                              color: _pink,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      RangeSlider(
                        values: RangeValues(tempMinPrice, tempMaxPrice),
                        min: 0,
                        max: _maximumPrice,
                        divisions: 50,
                        activeColor: _pink,
                        inactiveColor: _softGreen,
                        labels: RangeLabels(
                          tempMinPrice.round().toString(),
                          tempMaxPrice.round().toString(),
                        ),
                        onChanged: (values) {
                          sheetSetState(() {
                            tempMinPrice = values.start;
                            tempMaxPrice = values.end;
                          });
                        },
                      ),
                      const SizedBox(height: 22),
                      const Text(
                        'Minimum Rating',
                        style: TextStyle(
                          color: _deepRed,
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        children: [0.0, 3.0, 4.0, 4.5].map((rating) {
                          final selected = tempRating == rating;

                          return ChoiceChip(
                            label: Text(
                              rating == 0
                                  ? 'Any'
                                  : '${rating.toStringAsFixed(1)}+ ★',
                            ),
                            selected: selected,
                            onSelected: (_) {
                              sheetSetState(() {
                                tempRating = rating;
                              });
                            },
                            selectedColor: _softGreen,
                            backgroundColor: Colors.white,
                            labelStyle: TextStyle(
                              color: _deepRed,
                              fontWeight: selected
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                            side: BorderSide(
                              color: selected
                                  ? _pink
                                  : _pink.withValues(alpha: 0.15),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 28),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () {
                                sheetSetState(() {
                                  tempMinPrice = 0;
                                  tempMaxPrice = _maximumPrice;
                                  tempRating = 0;
                                  tempCategory = 0;
                                });
                              },
                              style: OutlinedButton.styleFrom(
                                foregroundColor: _pink,
                                side: const BorderSide(color: _pink),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 15,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              child: const Text('Reset'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 2,
                            child: ElevatedButton(
                              onPressed: () {
                                setState(() {
                                  _minPrice = tempMinPrice;
                                  _maxPrice = tempMaxPrice;
                                  _minRating = tempRating;
                                  _categoryIndex = tempCategory;
                                  _favoritesOnly = false;
                                  _navIndex = 0;
                                });

                                Navigator.pop(sheetContext);
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _pink,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 15,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              child: const Text(
                                'Apply Filters',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showSortSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return SafeArea(
          top: false,
          child: Container(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(sheetContext).size.height * 0.75,
            ),
            padding: const EdgeInsets.fromLTRB(22, 16, 22, 20),
            decoration: const BoxDecoration(
              color: _pageBackground,
              borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 42,
                      height: 5,
                      decoration: BoxDecoration(
                        color: _mutedGreen.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Sort Products',
                    style: TextStyle(
                      color: _deepRed,
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ...List.generate(_sortOptions.length, (index) {
                    final selected = _sort == index;

                    return Material(
                      color: Colors.transparent,
                      child: ListTile(
                        dense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 8,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        title: Text(
                          _sortOptions[index],
                          style: TextStyle(
                            color: _deepRed,
                            fontWeight: selected
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                        trailing: selected
                            ? const Icon(Icons.check_circle, color: _pink)
                            : const Icon(
                                Icons.circle_outlined,
                                color: _mutedGreen,
                              ),
                        onTap: () {
                          setState(() {
                            _sort = index;
                          });

                          Navigator.pop(sheetContext);
                        },
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSortButton() {
    return InkWell(
      onTap: _showSortSheet,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _pink.withValues(alpha: 0.14)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.sort_rounded, color: _pink, size: 19),
            const SizedBox(width: 6),
            Text(
              _sortOptions[_sort],
              style: const TextStyle(
                color: _deepRed,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.keyboard_arrow_down, color: _mutedGreen, size: 18),
          ],
        ),
      ),
    );
  }

  Widget _buildPromoSlide(_Promo promo) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 2),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF267A45), Color(0xFF123D28), Color(0xFF0B291B)],
        ),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
        boxShadow: [
          BoxShadow(
            color: _pink.withValues(alpha: 0.25),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            flex: 5,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF4A9A65),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.local_offer,
                        color: Colors.white,
                        size: 14,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        promo.badge,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    promo.big,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 38,
                      fontWeight: FontWeight.w800,
                      height: 1.05,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  promo.sub,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFFE2F0E2),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 14),
                InkWell(
                  onTap: () => openDetails(promo.product),
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Shop Now',
                          style: TextStyle(
                            color: Color(0xFF267A45),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(width: 4),
                        Icon(
                          Icons.arrow_forward,
                          color: Color(0xFF267A45),
                          size: 17,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 4,
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.96),
                borderRadius: BorderRadius.circular(22),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(17),
                child: Image.asset(
                  'assets/HomeBanner.png',
                  fit: BoxFit.cover,
                  width: double.infinity,
                  height: double.infinity,
                  errorBuilder: (context, error, stackTrace) {
                    return productImage(promo.product, iconSize: 50);
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBanner(double height) {
    return Column(
      children: [
        SizedBox(
          height: height,
          child: ScrollConfiguration(
            behavior: ScrollConfiguration.of(context).copyWith(
              dragDevices: {PointerDeviceKind.touch, PointerDeviceKind.mouse},
            ),
            child: PageView.builder(
              controller: _pageController,
              itemCount: _promos.length,
              onPageChanged: (index) {
                setState(() {
                  _bannerIndex = index;
                });
              },
              itemBuilder: (context, index) {
                return _buildPromoSlide(_promos[index]);
              },
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(_promos.length, (i) {
            final active = i == _bannerIndex;

            return AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              margin: const EdgeInsets.symmetric(horizontal: 4),
              width: active ? 20 : 8,
              height: 8,
              decoration: BoxDecoration(
                color: _pink.withValues(alpha: active ? 1 : 0.28),
                borderRadius: BorderRadius.circular(4),
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _sectionTitle(String title, VoidCallback onSeeAll, {Key? key}) {
    return Row(
      key: key,
      children: [
        Container(
          width: 5,
          height: 26,
          decoration: BoxDecoration(
            color: _pink,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: _deepRed,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        InkWell(
          onTap: onSeeAll,
          borderRadius: BorderRadius.circular(10),
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: Row(
              children: [
                Text('See all', style: TextStyle(color: _pink)),
                Icon(Icons.chevron_right, color: _pink, size: 20),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryRow() {
    return Row(
      children: List.generate(_categories.length, (i) {
        final c = _categories[i];
        final selected = _categoryIndex == i && !_favoritesOnly;

        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(
              right: i == _categories.length - 1 ? 0 : 10,
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(22),
              onTap: () {
                setState(() {
                  _categoryIndex = i;
                  _favoritesOnly = false;
                  _navIndex = 0;
                });
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(
                  vertical: 12,
                  horizontal: 6,
                ),
                decoration: _glass(radius: 22, alpha: selected ? 0.35 : 0.14)
                    .copyWith(
                      color: selected ? _softGreen : Colors.white,
                      border: Border.all(
                        color: selected
                            ? _pink.withValues(alpha: 0.45)
                            : _pink.withValues(alpha: 0.10),
                        width: selected ? 1.5 : 1,
                      ),
                    ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      height: 68,
                      width: double.infinity,
                      child: c.asset == null
                          ? Icon(c.icon, color: _pink, size: 40)
                          : assetImage(
                              c.asset!,
                              fallback: Icon(c.icon, color: _pink, size: 36),
                            ),
                    ),
                    const SizedBox(height: 8),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        c.label,
                        style: TextStyle(
                          color: _deepRed,
                          fontSize: 13,
                          fontWeight: selected
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildProductCard(Product product) {
    final rating = _ratingFor(product);
    final isFav = _favorites.contains(product.id);

    return InkWell(
      onTap: () => openDetails(product),
      borderRadius: BorderRadius.circular(24),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: _glass(radius: 24, alpha: 0.18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: productTileDecoration(18),
                      child: productImage(product, iconSize: 40),
                    ),
                  ),
                  Positioned(
                    top: 6,
                    right: 6,
                    child: InkWell(
                      onTap: () => _toggleFavorite(product),
                      customBorder: const CircleBorder(),
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: _softGreen,
                        ),
                        child: Icon(
                          isFav ? Icons.favorite : Icons.favorite_border,
                          color: _pink,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Text(
              product.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: _deepRed,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.star, color: Colors.amber, size: 15),
                const SizedBox(width: 4),
                Text(
                  '${rating[0]} (${rating[1]})',
                  style: const TextStyle(color: _mutedGreen, fontSize: 12),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    egp(product.price),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _deepRed,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                InkWell(
                  onTap: () => _addToCart(product),
                  customBorder: const CircleBorder(),
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: _pink,
                    ),
                    child: const Icon(
                      Icons.shopping_cart_outlined,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: _glass(radius: 24, alpha: 0.18),
      child: Column(
        children: [
          const Icon(Icons.search_off, color: _pink, size: 48),
          const SizedBox(height: 10),
          const Text(
            'No products found',
            style: TextStyle(
              color: _deepRed,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Try changing your search or filters.',
            style: TextStyle(color: _mutedGreen),
          ),
          const SizedBox(height: 14),
          TextButton.icon(
            onPressed: _resetFilters,
            icon: const Icon(Icons.refresh, color: _pink),
            label: const Text(
              'Clear all filters',
              style: TextStyle(color: _pink),
            ),
          ),
        ],
      ),
    );
  }

  Widget _navItem(
    int index,
    IconData icon,
    IconData activeIcon,
    String label, {
    int badge = 0,
  }) {
    final selected = _navIndex == index;

    return Expanded(
      child: InkWell(
        onTap: () => _onNavTap(index),
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 46,
                height: 36,
                decoration: BoxDecoration(
                  color: selected ? _softGreen : Colors.transparent,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Center(
                  child: Badge(
                    isLabelVisible: badge > 0,
                    backgroundColor: _pink,
                    textColor: Colors.white,
                    label: Text('$badge'),
                    child: Icon(
                      selected ? activeIcon : icon,
                      color: selected ? _pink : _mutedGreen,
                      size: 24,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: TextStyle(
                    color: _deepRed,
                    fontSize: 11,
                    fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavBar() {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListenableBuilder(
              listenable: cart,
              builder: (context, _) {
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.98),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: _pink.withValues(alpha: 0.14)),
                    boxShadow: [
                      BoxShadow(
                        color: _deepRed.withValues(alpha: 0.12),
                        blurRadius: 18,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      _navItem(0, Icons.home_outlined, Icons.home, 'Home'),
                      _navItem(
                        1,
                        Icons.grid_view_outlined,
                        Icons.grid_view_rounded,
                        'Categories',
                      ),
                      _navItem(
                        2,
                        Icons.favorite_border,
                        Icons.favorite,
                        'Favorites',
                      ),
                      _navItem(
                        3,
                        Icons.shopping_cart_outlined,
                        Icons.shopping_cart,
                        'Cart',
                        badge: cart.itemCount,
                      ),
                      _navItem(
                        4,
                        Icons.person_outline,
                        Icons.person,
                        'Profile',
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final deviceBottom = MediaQuery.of(context).padding.bottom;
    final products = _visibleProducts;

    final columns = screenWidth >= 1000
        ? 4
        : screenWidth >= 700
        ? 3
        : 2;

    final bannerHeight = screenWidth >= 700 ? 230.0 : 190.0;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        extendBody: true,
        backgroundColor: _pageBackground,
        bottomNavigationBar: _buildNavBar(),
        body: Stack(
          fit: StackFit.expand,
          children: [
            Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  'assets/LeafyBackground.png',
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color(0xFFF7FAF5),
                            Color(0xFFEDF5EC),
                            Color(0xFFF4F8F2),
                          ],
                        ),
                      ),
                    );
                  },
                ),

                Container(color: Colors.white.withValues(alpha: 0.18)),
              ],
            ),

            SafeArea(
              bottom: false,
              child: GlassScrollbar(
                controller: _scrollController,
                inset: EdgeInsets.fromLTRB(0, 8, 4, 96 + deviceBottom),
                child: ScrollConfiguration(
                  behavior: ScrollConfiguration.of(context)
                      .copyWith(scrollbars: false),
                  child: SingleChildScrollView(
                    controller: _scrollController,
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.only(bottom: 120),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1000),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 24, 0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildHeader(),
                              const SizedBox(height: 16),
                              _buildDeliveryInfo(),
                              const SizedBox(height: 16),
                              _buildSearchBar(),
                              _buildSearchSuggestions(),
                              _buildActiveFilterChips(),
                              const SizedBox(height: 18),
                              _buildBanner(bannerHeight),
                              const SizedBox(height: 22),
                              _sectionTitle('Categories', () {
                                setState(() {
                                  _categoryIndex = 0;
                                  _favoritesOnly = false;
                                  _navIndex = 0;
                                });
                              }, key: _categoriesKey),
                              const SizedBox(height: 14),
                              _buildCategoryRow(),
                              const SizedBox(height: 26),
                              _sectionTitle(
                                _productsTitle,
                                _resetFilters,
                                key: _productsKey,
                              ),
                              const SizedBox(height: 10),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    '${products.length} products',
                                    style: const TextStyle(
                                      color: _mutedGreen,
                                      fontSize: 13,
                                    ),
                                  ),
                                  _buildSortButton(),
                                ],
                              ),
                              const SizedBox(height: 14),
                              if (products.isEmpty)
                                _buildEmptyState()
                              else
                                GridView.builder(
                                  shrinkWrap: true,
                                  padding: EdgeInsets.zero,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: products.length,
                                  gridDelegate:
                                      SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: columns,
                                        crossAxisSpacing: 12,
                                        mainAxisSpacing: 12,
                                        childAspectRatio: 0.74,
                                      ),
                                  itemBuilder: (context, index) {
                                    return _buildProductCard(products[index]);
                                  },
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}