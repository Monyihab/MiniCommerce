
import 'package:material_ui/material_ui.dart';

import '../auth/login_page.dart';

class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

  static const Color darkGreen = Color(0xFF123D28);
  static const Color primaryGreen = Color(0xFF267A45);
  static const Color lightGreen = Color(0xFFF4F8F2);
  static const Color softGreen = Color(0xFFE2F0E2);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: lightGreen,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/LeafyBackground.png',
            fit: BoxFit.cover,
            alignment: Alignment.center,
          ),

          Container(
            color: Colors.white.withValues(alpha: 0.04),
          ),

          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isWide =
                    constraints.maxWidth >= 900 &&
                    constraints.maxHeight >= 650;

                if (isWide) {
                  return Padding(
                    padding: const EdgeInsets.all(20),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(28),
                      child: Row(
                        children: [
                          Expanded(
                            flex: 5,
                            child: _buildForestPanel(true),
                          ),
                          Expanded(
                            flex: 5,
                            child: _buildWelcomeContent(
                              context,
                              true,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return SingleChildScrollView(
                  child: Column(
                    children: [
                      _buildForestPanel(false),
                      _buildWelcomeContent(context, false),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildForestPanel(bool isWide) {
    return SizedBox(
      height: isWide ? null : 260,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/WelcomeTrees.jpg',
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              return Container(
                color: darkGreen,
                child: const Center(
                  child: Icon(
                    Icons.forest_rounded,
                    color: Colors.white,
                    size: 70,
                  ),
                ),
              );
            },
          ),

          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.10),
                  darkGreen.withValues(alpha: 0.85),
                ],
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.eco_rounded,
                  color: Color(0xFFB8E6A3),
                  size: 44,
                ),

                const SizedBox(height: 20),

                Text(
                  'A little closer\nto happiness.',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: isWide ? 36 : 32,
                    height: 1.2,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 12),

                Text(
                  'Discover something special every day.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWelcomeContent(
    BuildContext context,
    bool isWide,
  ) {
    final content = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 430),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 92,
            height: 92,
            decoration: const BoxDecoration(
              color: softGreen,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.shopping_bag_rounded,
              color: primaryGreen,
              size: 46,
            ),
          ),

          const SizedBox(height: 24),

          const Text(
            'MiniMart',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: darkGreen,
              fontSize: 34,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),

          const SizedBox(height: 14),

          const Text(
            'Welcome to a better way of shopping!',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: darkGreen,
              fontSize: 23,
              fontWeight: FontWeight.w700,
              height: 1.4,
            ),
          ),

          const SizedBox(height: 14),

          const Text(
            'Explore our collection and discover products '
            'you will love. Your next favorite find is just '
            'a few clicks away.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Color(0xFF718078),
              fontSize: 15,
              height: 1.7,
            ),
          ),

          const SizedBox(height: 30),

          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryGreen,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const LoginPage(),
                  ),
                );
              },
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Text(
                      'Explore MiniMart',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(width: 10),
                    Icon(Icons.arrow_forward_rounded),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(height: 22),

          const Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 7,
            children: [
              Icon(
                Icons.eco_rounded,
                color: primaryGreen,
                size: 17,
              ),
              Text(
                'A fresh shopping experience awaits',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Color(0xFF718078),
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ],
      ),
    );

    return Container(
      color: Colors.white.withValues(alpha: 0.82),
      padding: EdgeInsets.symmetric(
        horizontal: isWide ? 24 : 20,
        vertical: isWide ? 28 : 36,
      ),
      child: Center(
        child: isWide
            ? SingleChildScrollView(
                child: content,
              )
            : content,
      ),
    );
  }
}
