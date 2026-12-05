import 'package:material_ui/material_ui.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_colors.dart';
import '../../core/state/app_state.dart';
import '../../core/widgets/app_snackbar.dart';
import '../home/home_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';

    if (email.isEmpty) {
      return 'Please enter your email';
    }

    final emailRegex = RegExp(r'^[\w\.\-+]+@[\w\-]+(\.[\w\-]+)+$');

    if (!emailRegex.hasMatch(email)) {
      return 'Please enter a valid email address';
    }

    return null;
  }

  String? _validatePassword(String? value) {
    final password = value ?? '';

    if (password.isEmpty) {
      return 'Please enter your password';
    }

    if (password.length < 6) {
      return 'Password must be at least 6 characters';
    }

    return null;
  }

  void _login() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    UserSession.signIn(_emailController.text);

    showAppSnack(
      context,
      'Welcome back, ${_emailController.text.trim()}!',
      icon: Icons.check_circle_rounded,
      duration: const Duration(seconds: 3),
    );

    Navigator.push(
      context,
      MaterialPageRoute(
        settings: const RouteSettings(name: '/home'),
        builder: (context) => const HomePage(),
      ),
    );
  }

  Widget _buildForestPanel(bool isWide) {
    return SizedBox(
      height: isWide ? null : 230,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/TreesMiniMart.JPG',
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              return Container(
                color: kDarkEmerald,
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
                  Colors.black.withValues(alpha: 0.15),
                  const Color(0xFF082F1B).withValues(alpha: 0.78),
                ],
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(30),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.eco_rounded,
                  color: Color(0xFFB8E6A3),
                  size: 42,
                ),

                const SizedBox(height: 22),

                const Text(
                  'A little closer\nto happiness.',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 34,
                    height: 1.25,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 14),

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

  Widget _buildLoginForm(bool isWide) {
    final formContent = Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 76,
                  height: 76,
                  decoration: const BoxDecoration(
                    color: kSoftGreen,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.shopping_bag_rounded,
                    color: kPrimaryGreen,
                    size: 38,
                  ),
                ),
              ),

              const SizedBox(height: 22),

              const Text(
                'MiniMart',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: kDarkEmerald,
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 12),

              const Text(
                'Welcome back!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: kDarkEmerald,
                  fontSize: 23,
                  fontWeight: FontWeight.w700,
                ),
              ),

              const SizedBox(height: 8),

              const Text(
                'Sign in to continue shopping.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: kTextSecondary,
                  fontSize: 15,
                ),
              ),

              const SizedBox(height: 30),

              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                validator: _validateEmail,
                decoration: glassInput(
                  label: 'Email',
                  hint: 'Enter your email',
                  prefix: const Icon(Icons.email_outlined),
                ),
              ),

              const SizedBox(height: 18),

              TextFormField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                textInputAction: TextInputAction.done,
                validator: _validatePassword,
                onFieldSubmitted: (_) => _login(),
                decoration: glassInput(
                  label: 'Password',
                  hint: 'Enter your password',
                  prefix: const Icon(Icons.lock_outline),
                  suffix: IconButton(
                    tooltip: _obscurePassword
                        ? 'Show password'
                        : 'Hide password',
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_off
                          : Icons.visibility,
                    ),
                    onPressed: () {
                      setState(() {
                        _obscurePassword = !_obscurePassword;
                      });
                    },
                  ),
                ),
              ),

              const SizedBox(height: 26),

              SizedBox(
                height: 54,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kPrimaryGreen,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  onPressed: _login,
                  child: const Text(
                    'Login',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 24),

              const Text(
                'Enjoy a fresh shopping experience!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: kTextSecondary,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return Container(
      color: Colors.white.withValues(alpha: 0.82),
      padding: const EdgeInsets.symmetric(
        horizontal: 30,
        vertical: 38,
      ),
      child: isWide
          ? SingleChildScrollView(child: formContent)
          : formContent,
    );
  }

  @override
  Widget build(BuildContext context) {
    return GlassPage(
      title: 'Login',
      backTooltip: 'Back to Welcome',
      maxWidth: 1240,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Leafy background
          Image.asset(
            'assets/LeafyBackground.png',
            fit: BoxFit.cover,
          ),

          // Soft overlay
          Container(
            color: Colors.white.withValues(alpha: 0.12),
          ),

          GlassScrollView(
            centered: true,
            maxWidth: 1240,
            padding: const EdgeInsets.all(20),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 800;

                if (isWide) {
                  final panelHeight =
                      (MediaQuery.sizeOf(context).height - 150)
                          .clamp(400.0, 850.0)
                          .toDouble();

                  return SizedBox(
                    height: panelHeight,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(28),
                      child: Row(
                        crossAxisAlignment:
                            CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            flex: 5,
                            child: _buildForestPanel(true),
                          ),
                          Expanded(
                            flex: 5,
                            child: _buildLoginForm(true),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildForestPanel(false),

                    ClipRRect(
                      borderRadius:
                          const BorderRadius.vertical(
                        bottom: Radius.circular(28),
                      ),
                      child: _buildLoginForm(false),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
