
import 'package:flutter/material.dart';

import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_colors.dart';

class OrderConfirmationPage extends StatelessWidget {
  final OrderSummary order;

  const OrderConfirmationPage({
    super.key,
    required this.order,
  });

  Widget _row(
    String label,
    String value, {
    bool bold = false,
    Color? color,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: kTextSecondary,
                fontSize: bold ? 16 : 14,
                fontWeight:
                    bold ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: color ?? kDarkEmerald,
              fontSize: bold ? 19 : 14,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GlassPage(
      title: 'Order Confirmed',
      showBack: false,
      maxWidth: 480,
      body: GlassScrollView(
        centered: true,
        maxWidth: 480,
        child: GlassCard(
          bottomMargin: 0,
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 88,
                  height: 88,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: kSoftGreen,
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    color: kPrimaryGreen,
                    size: 56,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Thank you, ${UserSession.name}!',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: kDarkEmerald,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Your order has been placed successfully.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: kTextSecondary,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 18),
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: kSoftGreen,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Order ${order.number}',
                    style: const TextStyle(
                      color: kDarkEmerald,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const Divider(
                height: 32,
                color: kSoftGreen,
              ),
              ...order.items.map(
                (item) => _row(
                  '${item.quantity} x ${item.product.name}',
                  egp(item.total),
                ),
              ),
              const Divider(
                height: 28,
                color: kSoftGreen,
              ),
              _row('Subtotal', egp(order.subtotal)),
              if (order.discount > 0)
                _row(
                  'Discount',
                  '- ${egp(order.discount)}',
                  color: kSuccess,
                ),
              _row('Shipping', egp(order.shipping)),
              const SizedBox(height: 6),
              _row(
                'Total',
                egp(order.total),
                bold: true,
                color: kPrimaryGreen,
              ),
              const SizedBox(height: 22),
              const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.local_shipping_outlined,
                    color: kPrimaryGreen,
                    size: 20,
                  ),
                  SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Estimated delivery: 3-5 working days',
                      style: TextStyle(
                        color: kTextSecondary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              SizedBox(
                height: 52,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kPrimaryGreen,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: () {
                    Navigator.popUntil(
                      context,
                      (route) => route.settings.name == '/home',
                    );
                  },
                  icon: const Icon(Icons.storefront),
                  label: const Text(
                    'Continue Shopping',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
