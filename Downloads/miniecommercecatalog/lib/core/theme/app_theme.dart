
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../state/app_state.dart';
import '../widgets/glass_scrollbar.dart';
import 'app_colors.dart';
const Color kPink = kPrimaryGreen;
const Color kDeepRed = kDarkEmerald;
const Color kNavRed = kPrimaryGreen;
const Color kSoftPink = kSoftGreen;

BoxDecoration glassDecoration({
  double radius = 24,
  double alpha = 1,
}) {
  return BoxDecoration(
    color: Colors.white.withValues(alpha: alpha),
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: kSoftGreen),
    boxShadow: [
      BoxShadow(
        color: kDarkEmerald.withValues(alpha: 0.06),
        blurRadius: 16,
        offset: const Offset(0, 5),
      ),
    ],
  );
}

class GradientBackground extends StatelessWidget {
  const GradientBackground({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            kDarkEmerald,
            kPrimaryGreen,
            kAccentGreen,
          ],
        ),
      ),
    );
  }
}

class GlassCircleButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;
  final int badge;

  const GlassCircleButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.tooltip,
    this.badge = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip ?? '',
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: kSoftGreen,
          ),
          child: Center(
            child: Badge(
              isLabelVisible: badge > 0,
              backgroundColor: kPrimaryGreen,
              textColor: Colors.white,
              label: Text('$badge'),
              child: Icon(
                icon,
                color: kDarkEmerald,
                size: 24,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class GlassPage extends StatelessWidget {
  final String? title;
  final Widget? titleWidget;
  final bool showBack;
  final String backTooltip;
  final List<Widget> actions;
  final Widget body;
  final Widget? bottomBar;
  final double maxWidth;

  const GlassPage({
    super.key,
    this.title,
    this.titleWidget,
    this.showBack = true,
    this.backTooltip = 'Back',
    this.actions = const [],
    required this.body,
    this.bottomBar,
    this.maxWidth = 1000,
  });

  Widget _header(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Row(
            children: [
              if (showBack) ...[
                GlassCircleButton(
                  icon: Icons.arrow_back,
                  tooltip: backTooltip,
                  onTap: () => Navigator.pop(context),
                ),
                const SizedBox(width: 14),
              ],
              Expanded(
                child: titleWidget ??
                    Text(
                      title ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: kDarkEmerald,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
              ),
              for (final action in actions) ...[
                const SizedBox(width: 10),
                action,
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: kBackground,
        body: SafeArea(
          child: Column(
            children: [
              _header(context),
              Expanded(child: body),
              if (bottomBar != null) bottomBar!,
            ],
          ),
        ),
      ),
    );
  }
}

class GlassScrollView extends StatefulWidget {
  final Widget child;
  final double maxWidth;
  final EdgeInsets padding;
  final bool centered;

  const GlassScrollView({
    super.key,
    required this.child,
    this.maxWidth = 1000,
    this.padding = const EdgeInsets.fromLTRB(16, 8, 24, 24),
    this.centered = false,
  });

  @override
  State<GlassScrollView> createState() => _GlassScrollViewState();
}

class _GlassScrollViewState extends State<GlassScrollView> {
  final ScrollController _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scrollbar(
      controller: _controller,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            controller: _controller,
            padding: widget.padding,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: widget.centered
                    ? (constraints.maxHeight - widget.padding.vertical)
                        .clamp(0.0, double.infinity)
                        .toDouble()
                    : 0,
              ),
              child: Align(
                alignment: widget.centered
                    ? Alignment.center
                    : Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: widget.maxWidth,
                  ),
                  child: widget.child,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double bottomMargin;
  final double radius;

  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.bottomMargin = 14,
    this.radius = 24,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: EdgeInsets.only(bottom: bottomMargin),
      padding: padding,
      decoration: glassDecoration(radius: radius),
      child: child,
    );
  }
}

class CardHeader extends StatelessWidget {
  final IconData icon;
  final String title;

  const CardHeader({
    super.key,
    required this.icon,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: kSoftGreen,
          ),
          child: Icon(
            icon,
            color: kPrimaryGreen,
            size: 20,
          ),
        ),
        const SizedBox(width: 12),
        Text(
          title,
          style: const TextStyle(
            color: kDarkEmerald,
            fontSize: 17,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String text;
  final EdgeInsetsGeometry padding;

  const SectionTitle(
    this.text, {
    super.key,
    this.padding = const EdgeInsets.only(top: 22, bottom: 12),
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Row(
        children: [
          Container(
            width: 5,
            height: 26,
            decoration: BoxDecoration(
              color: kAccentGreen,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: kDarkEmerald,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

ButtonStyle whiteButtonStyle({
  EdgeInsetsGeometry padding =
      const EdgeInsets.symmetric(vertical: 16),
}) {
  return ElevatedButton.styleFrom(
    backgroundColor: Colors.white,
    foregroundColor: kPrimaryGreen,
    elevation: 0,
    padding: padding,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(30),
    ),
  );
}

ButtonStyle glassOutlinedButtonStyle({
  EdgeInsetsGeometry padding = const EdgeInsets.all(14),
}) {
  return OutlinedButton.styleFrom(
    foregroundColor: kPrimaryGreen,
    backgroundColor: kSoftGreen,
    side: const BorderSide(color: kAccentGreen),
    padding: padding,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(30),
    ),
  );
}

InputDecoration glassInput({
  String? label,
  String? hint,
  Widget? prefix,
  Widget? suffix,
  String? errorText,
  double radius = 18,
  bool dense = false,
}) {
  OutlineInputBorder border(Color color, [double width = 1]) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(radius),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  return InputDecoration(
    isDense: dense,
    labelText: label,
    hintText: hint,
    errorText: errorText,
    prefixIcon: prefix,
    suffixIcon: suffix,
    filled: true,
    fillColor: Colors.white,
    labelStyle: const TextStyle(color: kTextSecondary),
    floatingLabelStyle: const TextStyle(color: kPrimaryGreen),
    hintStyle: const TextStyle(color: kTextSecondary),
    prefixIconColor: kPrimaryGreen,
    suffixIconColor: kPrimaryGreen,
    errorStyle: const TextStyle(
      color: kError,
      fontWeight: FontWeight.bold,
    ),
    contentPadding: const EdgeInsets.symmetric(
      horizontal: 16,
      vertical: 15,
    ),
    enabledBorder: border(kSoftGreen),
    focusedBorder: border(kPrimaryGreen, 1.6),
    errorBorder: border(kError, 1.2),
    focusedErrorBorder: border(kError, 1.8),
    border: border(kSoftGreen),
  );
}

class GlassBottomBar extends StatelessWidget {
  final Widget child;
  final double maxWidth;

  const GlassBottomBar({
    super.key,
    required this.child,
    this.maxWidth = 700,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: 12,
              ),
              decoration: BoxDecoration(
                color: kPrimaryGreen,
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                  BoxShadow(
                    color: kDarkEmerald.withValues(alpha: 0.15),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

class CartHeaderButton extends StatelessWidget {
  final VoidCallback onTap;

  const CartHeaderButton({
    super.key,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: cart,
      builder: (context, _) {
        return GlassCircleButton(
          icon: Icons.shopping_cart_outlined,
          tooltip: 'Cart',
          badge: cart.itemCount,
          onTap: onTap,
        );
      },
    );
  }
}
