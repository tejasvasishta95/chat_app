import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../utils/app_theme.dart';
import '../widgets/prism_widgets.dart';
import 'permissions_screen.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  /// Sends a password reset email to the address typed above.
  Future<void> _forgotPassword() async {
    final messenger = ScaffoldMessenger.of(context);
    final email = _email.text.trim();
    if (!email.contains('@')) {
      messenger.showSnackBar(const SnackBar(
          content: Text('Type your email above, then tap "Forgot password?"')));
      return;
    }
    try {
      await AuthService.instance.sendPasswordReset(email);
      messenger.showSnackBar(SnackBar(
          content: Text('Password reset email sent to $email. Check your inbox.')));
    } on AuthException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _signIn() async {
    if (_loading) return; // already signing in: ignore extra taps / Enter
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await AuthService.instance
          .signIn(email: _email.text.trim(), password: _password.text);
      if (!mounted) return;
      openAppAfterLogin(context);
    } on AuthException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = PrismColors.of(context);
    return Scaffold(
      body: PrismBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 470),
                child: Column(
                  children: [
                    PrismCard(
                      radius: 30,
                      padding: const EdgeInsets.fromLTRB(24, 32, 24, 26),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          children: [
                            const PrismLogo(),
                            const SizedBox(height: 24),
                            Text(
                              'Welcome back to Prism',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.5,
                                color: c.ink,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Private conversations. Simply connected.',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 14, color: c.muted),
                            ),
                            const SizedBox(height: 28),
                            PrismField(
                              label: 'Email',
                              hint: 'you@example.com',
                              controller: _email,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              validator: (v) =>
                                  (v == null || !v.trim().contains('@'))
                                      ? 'Enter a valid email'
                                      : null,
                            ),
                            const SizedBox(height: 18),
                            PrismField(
                              label: 'Password',
                              hint: 'Enter your password',
                              controller: _password,
                              isPassword: true,
                              textInputAction: TextInputAction.done,
                              onSubmitted: (_) => _signIn(),
                              validator: (v) => (v == null || v.isEmpty)
                                  ? 'Enter your password'
                                  : null,
                              labelAction: GestureDetector(
                                onTap: _forgotPassword,
                                child: Text(
                                  'Forgot password?',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: c.accent,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 24),
                            GradientButton(
                              label: 'Sign in',
                              loading: _loading,
                              onPressed: _signIn,
                            ),
                            const SizedBox(height: 24),
                            const OrDivider(text: 'or continue with'),
                            const SizedBox(height: 18),
                            SocialButtons(
                              onTap: (p) =>
                                  showComingSoon(context, '$p sign-in'),
                            ),
                            const SizedBox(height: 24),
                            Wrap(
                              alignment: WrapAlignment.center,
                              children: [
                                Text('New to Prism? ',
                                    style: TextStyle(
                                        fontSize: 14, color: c.muted)),
                                GestureDetector(
                                  onTap: () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                        builder: (_) => const RegisterScreen()),
                                  ),
                                  child: Text(
                                    'Create an account',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: c.accent,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),
                            Text(
                              "By continuing, you agree to Prism's Terms of Service and Privacy Policy.",
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 11, color: c.faint),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    const PrismTagline(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "STAY HUMAN • STAY CONNECTED"
class PrismTagline extends StatelessWidget {
  const PrismTagline({super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      'STAY HUMAN • STAY CONNECTED',
      style: TextStyle(
        fontSize: 10,
        letterSpacing: 2.4,
        color: PrismColors.of(context).faint,
      ),
    );
  }
}
