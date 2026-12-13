
import 'package:material_ui/material_ui.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/app_colors.dart';
import '../../core/state/app_state.dart';
import '../../core/widgets/app_snackbar.dart';
import '../home/home_page.dart';
import 'register_page.dart';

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
  bool _isLoading = false;
  String? _loadingMethod;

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

    final emailRegex =
        RegExp(r"^[\w.!#$%&'*+/=?^`{|}~-]+@[\w-]+(\.[\w-]+)+$");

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

  void _openHome(String email) {
    UserSession.signIn(email);

    showAppSnack(
      context,
      'Welcome back, $email!',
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

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
      _loadingMethod = 'email';
    });

    try {
      final credential =
          await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      final user = credential.user;

      if (user == null) {
        throw FirebaseAuthException(
          code: 'user-not-found',
          message: 'Unable to retrieve your account.',
        );
      }

      await user.reload();

      final refreshedUser = FirebaseAuth.instance.currentUser;

      if (refreshedUser == null) {
        throw FirebaseAuthException(
          code: 'user-not-found',
          message: 'Unable to retrieve your account.',
        );
      }

      if (!refreshedUser.emailVerified) {
        String message;

        try {
          await refreshedUser.sendEmailVerification();

          message =
              'Your email is not verified yet. A new verification link has been sent. Please check your inbox and spam folder.';
        } catch (e) {
          message =
              'Your email is not verified. Please try again later to receive a verification link.';
        } finally {
          await FirebaseAuth.instance.signOut();
          UserSession.signOut();
        }

        if (!mounted) return;

        showAppSnack(
          context,
          message,
          icon: Icons.mark_email_unread_rounded,
          duration: const Duration(seconds: 6),
        );

        return;
      }

      if (!mounted) return;

      _openHome(
        refreshedUser.email ?? _emailController.text.trim(),
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      String message;

      switch (e.code) {
        case 'user-not-found':
          message =
              'No account found with this email. Please register first.';
          break;

        case 'wrong-password':
        case 'invalid-credential':
          message = 'Invalid email or password. Please try again.';
          break;

        case 'user-disabled':
          message = 'This account has been disabled.';
          break;

        case 'too-many-requests':
          message = 'Too many attempts. Please try again later.';
          break;

        case 'network-request-failed':
          message = 'Check your internet connection.';
          break;

        case 'operation-not-allowed':
          message =
              'Email and password login is not enabled in Firebase.';
          break;

        default:
          message = e.message ?? 'Login failed. Please try again.';
      }

      showAppSnack(
        context,
        message,
        icon: Icons.error_outline_rounded,
        duration: const Duration(seconds: 4),
      );
    } catch (e) {
      if (!mounted) return;

      showAppSnack(
        context,
        'Something went wrong. Please try again.',
        icon: Icons.error_outline_rounded,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _loadingMethod = null;
        });
      }
    }
  }

  Future<void> _loginWithGoogle() async {
    setState(() {
      _isLoading = true;
      _loadingMethod = 'google';
    });

    try {
      final provider = GoogleAuthProvider()
        ..addScope('email')
        ..setCustomParameters({
          'prompt': 'select_account',
        });

      final credential =
          await FirebaseAuth.instance.signInWithPopup(provider);

      if (!mounted) return;

      final user = credential.user;

      if (user == null) {
        throw FirebaseAuthException(
          code: 'google-sign-in-failed',
          message: 'Google sign-in did not return a user.',
        );
      }

      _openHome(user.email ?? 'Google customer');
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      String message;

      switch (e.code) {
        case 'popup-closed-by-user':
          message = 'Google sign-in was cancelled.';
          break;

        case 'popup-blocked':
          message =
              'Your browser blocked the Google sign-in popup. Allow popups and try again.';
          break;

        case 'account-exists-with-different-credential':
          message =
              'An account already exists with this email using another login method.';
          break;

        case 'unauthorized-domain':
          message = 'This domain is not authorized in Firebase.';
          break;

        case 'operation-not-allowed':
          message = 'Google sign-in is not enabled in Firebase.';
          break;

        case 'network-request-failed':
          message = 'Check your internet connection.';
          break;

        default:
          message =
              e.message ?? 'Google sign-in failed. Please try again.';
      }

      showAppSnack(
        context,
        message,
        icon: Icons.error_outline_rounded,
        duration: const Duration(seconds: 4),
      );
    } catch (e) {
      if (!mounted) return;

      showAppSnack(
        context,
        'Unable to sign in with Google. Please try again.',
        icon: Icons.error_outline_rounded,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _loadingMethod = null;
        });
      }
    }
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
                  const Color(0xFF082F1B)
                      .withValues(alpha: 0.78),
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

              SizedBox(
                height: 52,
                child: OutlinedButton(
                  onPressed:
                      _isLoading ? null : _loginWithGoogle,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: kDarkEmerald,
                    backgroundColor: Colors.white,
                    side: BorderSide(
                      color: Colors.grey.shade300,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: _loadingMethod == 'google'
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: kPrimaryGreen,
                          ),
                        )
                      : const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'G',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF4285F4),
                              ),
                            ),
                            SizedBox(width: 12),
                            Text(
                              'Continue with Google',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                ),
              ),

              const SizedBox(height: 24),

              Row(
                children: [
                  Expanded(
                    child: Divider(
                      color: Colors.grey.shade400,
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      'OR CONTINUE WITH EMAIL',
                      style: TextStyle(
                        color: kTextSecondary,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Divider(
                      color: Colors.grey.shade400,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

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
                  hint: 'Enter your MiniMart password',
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
                    disabledBackgroundColor:
                        kPrimaryGreen.withValues(alpha: 0.6),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  onPressed: _isLoading ? null : _login,
                  child: _loadingMethod == 'email'
                      ? const SizedBox(
                          height: 23,
                          width: 23,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text(
                          'Login',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),

              const SizedBox(height: 12),

              TextButton(
                onPressed: _isLoading
                    ? null
                    : () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                const RegisterPage(),
                          ),
                        );
                      },
                child: const Text(
                  "Don't have an account? Create one",
                  style: TextStyle(
                    color: kPrimaryGreen,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ),

              const SizedBox(height: 12),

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
          Image.asset(
            'assets/LeafyBackground.png',
            fit: BoxFit.cover,
          ),
          Container(
            color: Colors.white.withValues(alpha: 0.04),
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
