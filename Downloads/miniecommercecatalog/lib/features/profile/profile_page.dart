import 'package:material_ui/material_ui.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/app_colors.dart';
import '../../core/state/app_state.dart';
import '../cart/checkout_page.dart';
import '../auth/login_page.dart';
import '../../core/widgets/app_snackbar.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  void _snack(
    String message, {
    IconData icon = Icons.check_circle_outline,
  }) {
    showAppSnack(context, message, icon: icon);
  }

  Future<void> _editText({
    required String title,
    required String label,
    required String initial,
    required String emptyMessage,
    required Function(String) onSave,
  }) async {
    final controller = TextEditingController(text: initial);

    final value = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        title: Text(
          title,
          style: const TextStyle(color: kDarkEmerald),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: const TextStyle(color: kTextPrimary),
          decoration: glassInput(label: label),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: kPrimaryGreen,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              if (controller.text.trim().isEmpty) {
                _snack(emptyMessage);
                return;
              }

              Navigator.pop(
                dialogContext,
                controller.text.trim(),
              );
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );

    controller.dispose();

    if (!mounted || value == null) return;

    setState(() {
      onSave(value);
    });

    _snack('Changes saved');
  }

  Future<void> _changePassword() async {
    final newController = TextEditingController();
    final confirmController = TextEditingController();
    bool obscure = true;

    final changed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, updateDialog) => AlertDialog(
          backgroundColor: Colors.white,
          title: const Text(
            'Change Password',
            style: TextStyle(color: kDarkEmerald),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: newController,
                obscureText: obscure,
                decoration: glassInput(
                  label: 'New password',
                  suffix: IconButton(
                    icon: Icon(
                      obscure
                          ? Icons.visibility_off
                          : Icons.visibility,
                    ),
                    onPressed: () {
                      updateDialog(() {
                        obscure = !obscure;
                      });
                    },
                  ),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: confirmController,
                obscureText: obscure,
                decoration: glassInput(
                  label: 'Confirm password',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: kPrimaryGreen,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                if (newController.text.length < 6) {
                  _snack(
                    'Password must be at least 6 characters',
                  );
                  return;
                }

                if (newController.text != confirmController.text) {
                  _snack('Passwords do not match');
                  return;
                }

                Navigator.pop(dialogContext, true);
              },
              child: const Text('Update'),
            ),
          ],
        ),
      ),
    );

    newController.dispose();
    confirmController.dispose();

    if (!mounted || changed != true) return;

    _snack(
      'Password updated',
      icon: Icons.lock_outline,
    );
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text(
          'Logout',
          style: TextStyle(color: kDarkEmerald),
        ),
        content: const Text(
          'Are you sure you want to log out?',
          style: TextStyle(color: kTextSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: kError,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true) return;

    try {
      // Sign out from Firebase Authentication.
      await FirebaseAuth.instance.signOut();

      // Clear the local application session.
      UserSession.signOut();

      // Clear the shopping cart.
      cart.clear();

      if (!mounted) return;

      // Navigate directly to LoginPage and clear previous routes.
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          settings: const RouteSettings(name: '/login'),
          builder: (_) => const LoginPage(),
        ),
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;

      _snack(
        'Unable to log out. Please try again.',
        icon: Icons.error_outline,
      );
    }
  }

  void _showOrders() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(28),
        ),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(20),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Your Orders',
                style: TextStyle(
                  color: kDarkEmerald,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              if (orderHistory.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Center(
                    child: Text(
                      'You have not placed any orders yet.',
                      style: TextStyle(color: kTextSecondary),
                    ),
                  ),
                )
              else
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: orderHistory.map(_orderRow).toList(),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _orderRow(OrderSummary order) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: kBackground,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          const CircleAvatar(
            backgroundColor: kSoftGreen,
            child: Icon(
              Icons.receipt_long,
              color: kPrimaryGreen,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  order.number,
                  style: const TextStyle(
                    color: kDarkEmerald,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '${order.itemCount} items',
                  style: const TextStyle(
                    color: kTextSecondary,
                  ),
                ),
              ],
            ),
          ),
          Text(
            egp(order.total),
            style: const TextStyle(
              color: kPrimaryGreen,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  void _showCoupons() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text(
          'Coupons',
          style: TextStyle(color: kDarkEmerald),
        ),
        content: Text(
          '$discountCode: 10% off your order.\nApply it on the checkout screen.',
          style: const TextStyle(color: kTextSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _trackOrder() {
    if (orderHistory.isEmpty) {
      _snack(
        'You have no orders to track yet',
        icon: Icons.info_outline,
      );
      return;
    }

    final latest = orderHistory.first;

    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text(
          'Track Order',
          style: TextStyle(color: kDarkEmerald),
        ),
        content: Text(
          'Order ${latest.number}\n'
          'Status: Processing\n'
          'Estimated delivery: 3-5 working days',
          style: const TextStyle(
            color: kTextSecondary,
            height: 1.6,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _openCart() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const CheckoutPage(),
      ),
    );
  }

  Widget _shortcut({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(
            vertical: 20,
            horizontal: 8,
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: kSoftGreen),
            boxShadow: [
              BoxShadow(
                color: kDarkEmerald.withValues(alpha: 0.05),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              Icon(
                icon,
                color: kPrimaryGreen,
                size: 27,
              ),
              const SizedBox(height: 8),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: kDarkEmerald,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _settingTile({
    required IconData icon,
    required String title,
    String? subtitle,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: kSoftGreen),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          onTap: onTap,
          leading: Container(
            width: 42,
            height: 42,
            decoration: const BoxDecoration(
              color: kSoftGreen,
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: kPrimaryGreen,
            ),
          ),
          title: Text(
            title,
            style: const TextStyle(
              color: kDarkEmerald,
              fontWeight: FontWeight.w600,
            ),
          ),
          subtitle: subtitle == null
              ? null
              : Text(
                  subtitle,
                  style: const TextStyle(color: kTextSecondary),
                ),
          trailing: trailing ??
              const Icon(
                Icons.chevron_right,
                color: kPrimaryGreen,
              ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final initial = UserSession.name.isEmpty
        ? '?'
        : UserSession.name[0].toUpperCase();

    return GlassPage(
      maxWidth: 600,
      title: 'My Profile',
      actions: [
        IconButton(
          tooltip: 'Logout',
          onPressed: _logout,
          icon: const Icon(
            Icons.logout,
            color: kError,
          ),
        ),
      ],
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/LeafyBackground.png',
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              return const GradientBackground();
            },
          ),
          Container(
            color: Colors.white.withValues(alpha: 0.48),
          ),
          GlassScrollView(
            maxWidth: 600,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: kSoftGreen),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 34,
                        backgroundColor: kSoftGreen,
                        child: Text(
                          initial,
                          style: const TextStyle(
                            color: kPrimaryGreen,
                            fontSize: 30,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Hello, ${UserSession.name}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: kDarkEmerald,
                                fontSize: 21,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              UserSession.email.isEmpty
                                  ? 'No email'
                                  : UserSession.email,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: kTextSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    _shortcut(
                      icon: Icons.receipt_long_outlined,
                      title: 'Your Orders',
                      onTap: _showOrders,
                    ),
                    const SizedBox(width: 10),
                    _shortcut(
                      icon: Icons.shopping_cart_outlined,
                      title: 'Your Cart',
                      onTap: _openCart,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _shortcut(
                      icon: Icons.local_offer_outlined,
                      title: 'Coupons',
                      onTap: _showCoupons,
                    ),
                    const SizedBox(width: 10),
                    _shortcut(
                      icon: Icons.local_shipping_outlined,
                      title: 'Track Order',
                      onTap: _trackOrder,
                    ),
                  ],
                ),
                const SectionTitle('Account Settings'),
                _settingTile(
                  icon: Icons.person_outline,
                  title: 'Edit Profile',
                  subtitle: UserSession.name,
                  onTap: () => _editText(
                    title: 'Edit Profile',
                    label: 'Full name',
                    initial: UserSession.name,
                    emptyMessage: 'Name cannot be empty',
                    onSave: (value) => UserSession.name = value,
                  ),
                ),
                _settingTile(
                  icon: Icons.location_on_outlined,
                  title: 'Saved Addresses',
                  subtitle: UserSession.address.isEmpty
                      ? 'Not set'
                      : UserSession.address,
                  onTap: () => _editText(
                    title: 'Saved Addresses',
                    label: 'Delivery address',
                    initial: UserSession.address,
                    emptyMessage: 'Address cannot be empty',
                    onSave: (value) => UserSession.address = value,
                  ),
                ),
                _settingTile(
                  icon: Icons.lock_outline,
                  title: 'Change Password',
                  onTap: _changePassword,
                ),
                _settingTile(
                  icon: Icons.notifications_none,
                  title: 'Notifications Settings',
                  trailing: Switch(
                    value: UserSession.notifications,
                    activeTrackColor: kPrimaryGreen,
                    onChanged: (value) {
                      setState(() {
                        UserSession.notifications = value;
                      });
                    },
                  ),
                  onTap: () {
                    setState(() {
                      UserSession.notifications =
                          !UserSession.notifications;
                    });
                  },
                ),
                const SizedBox(height: 20),
                OutlinedButton.icon(
                  onPressed: _logout,
                  icon: const Icon(Icons.logout),
                  label: const Text('Logout'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: kError,
                    side: const BorderSide(color: kError),
                    padding: const EdgeInsets.symmetric(
                      vertical: 15,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}