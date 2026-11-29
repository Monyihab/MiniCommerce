import 'package:flutter/material.dart';
import '../../core/models/product.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/product_image.dart';
import '../cart/checkout_page.dart';
import '../../core/utils/page_transitions.dart';
import '../../core/widgets/app_snackbar.dart';

class DetailsPage extends StatelessWidget {
  final Product product;

  const DetailsPage({
    super.key,
    required this.product,
  });

  void _openCart(BuildContext context) {
    Navigator.push(
      context,
      slideFadeRoute(page: const CheckoutPage()),
    );
  }

  void _addToCart(BuildContext context) {
    cart.add(product);

    showAppSnack(
      context,
      '${product.name} added to cart',
      icon: Icons.add_shopping_cart,
      actionLabel: 'VIEW CART',
      onAction: () => _openCart(context),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GlassPage(
      title: 'Product Details',
      backTooltip: 'Back to Home',
      maxWidth: 700,
      actions: [
        CartHeaderButton(onTap: () => _openCart(context)),
      ],
      body: GlassScrollView(
        maxWidth: 700,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: 260,
              padding: const EdgeInsets.all(20),
              decoration: productHeroDecoration(),
              child: productImage(product, iconSize: 80),
            ),
            const SizedBox(height: 16),
            Container(
              clipBehavior: Clip.antiAlias,
              decoration: glassDecoration(radius: 24, alpha: 0.18),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(width: 5, color: kPink),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              product.name,
                              style: const TextStyle(
                                fontSize: 25,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              product.category,
                              style: const TextStyle(
                                fontSize: 15,
                                color: Colors.white70,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              product.description,
                              style: const TextStyle(
                                fontSize: 17,
                                height: 1.6,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 20),
                            Divider(
                              color: Colors.white.withValues(alpha: 0.25),
                              height: 1,
                            ),
                            const SizedBox(height: 20),
                            Text(
                              egp(product.price),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 26,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 20),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                style: whiteButtonStyle(
                                  padding: const EdgeInsets.all(14),
                                ),
                                onPressed: () => _addToCart(context),
                                icon: const Icon(Icons.add_shopping_cart),
                                label: const Text(
                                  'Add to Cart',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                style: glassOutlinedButtonStyle(),
                                onPressed: () => Navigator.pop(context),
                                icon: const Icon(Icons.arrow_back),
                                label: const Text('Back to Home'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}