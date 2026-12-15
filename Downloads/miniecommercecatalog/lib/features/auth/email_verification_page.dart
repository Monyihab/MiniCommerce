
import 'package:material_ui/material_ui.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/services/firestore_service.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../home/home_page.dart';

class EmailVerificationPage extends StatefulWidget {
  const EmailVerificationPage({super.key});

  @override
  State<EmailVerificationPage> createState() =>
      _EmailVerificationPageState();
}

class _EmailVerificationPageState extends State<EmailVerificationPage> {
  bool _isChecking = false;
  bool _isResending = false;

  Future<void> _checkVerification() async {
    setState(() => _isChecking = true);

    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        throw Exception('Your session has expired. Please log in again.');
      }

      await user.reload();

      final refreshedUser = FirebaseAuth.instance.currentUser;

      if (refreshedUser == null) {
        throw Exception('Unable to retrieve your account.');
      }

      if (!refreshedUser.emailVerified) {
        if (mounted) {
          _showMessage(
            'Your email is not verified yet. Please check your inbox.',
            isError: true,
          );
        }
        return;
      }

      await FirestoreService.updateEmailVerification(refreshedUser);

      UserSession.signIn(
        refreshedUser.email ?? '',
        name: refreshedUser.displayName,
      );

      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          settings: const RouteSettings(name: '/home'),
          builder: (_) => const HomePage(),
        ),
        (route) => false,
      );
    } catch (e) {
      if (mounted) {
        _showMessage(
          'Unable to verify your email. Please try again.',
          isError: true,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isChecking = false);
      }
    }
  }

  Future<void> _resendEmail() async {
    setState(() => _isResending = true);

    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        throw Exception('No active account.');
      }

      await user.sendEmailVerification();

      if (mounted) {
        _showMessage('A new verification email has been sent.');
      }
    } catch (e) {
      if (mounted) {
        _showMessage(
          'Could not send the email. Please try again later.',
          isError: true,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isResending = false);
      }
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor:
            isError ? Colors.red.shade700 : kPrimaryGreen,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final email = FirebaseAuth.instance.currentUser?.email ?? '';

    return Scaffold(
      backgroundColor: const Color(0xFFF4F8F2),
      appBar: AppBar(
        title: const Text('Email Verification'),
        backgroundColor: kPrimaryGreen,
        foregroundColor: Colors.white,
        automaticallyImplyLeading: false,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.mark_email_read_rounded,
                    size: 76,
                    color: kPrimaryGreen,
                  ),
                  const SizedBox(height: 22),
                  const Text(
                    'Verify Your Email',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: kDarkEmerald,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'We have sent a verification link to:',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.black54),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    email,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: kPrimaryGreen,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Open your inbox, click the verification link, '
                    'then return here and confirm your email. '
                    'You will be taken directly to MiniMart.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.black54,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 28),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed:
                          _isChecking ? null : _checkVerification,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: kPrimaryGreen,
                        foregroundColor: Colors.white,
                      ),
                      child: _isChecking
                          ? const CircularProgressIndicator(
                              color: Colors.white,
                            )
                          : const Text('I Have Verified My Email'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: _isResending ? null : _resendEmail,
                    child: _isResending
                        ? const CircularProgressIndicator()
                        : const Text(
                            'Resend Verification Email',
                            style: TextStyle(color: kPrimaryGreen),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
