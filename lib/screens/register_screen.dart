import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../utils/app_theme.dart';
import '../widgets/prism_widgets.dart';
import 'home_screen.dart';
import 'login_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _username.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await AuthService.instance.register(
        username: _username.text.trim(),
        email: _email.text.trim(),
        password: _password.text,
      );
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const HomeScreen()),
        (_) => false,
      );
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
                      padding: const EdgeInsets.fromLTRB(24, 28, 24, 26),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Brand row
                            Row(
                              children: [
                                const PrismLogo(size: 46),
                                const SizedBox(width: 12),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Prism',
                                        style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w700,
                                          color: c.ink,
                                        )),
                                    Text('STAY HUMAN. STAY CONNECTED.',
                                        style: TextStyle(
                                          fontSize: 9,
                                          letterSpacing: 1.4,
                                          color: c.faint,
                                        )),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 26),
                            Text('GET STARTED',
                                style: TextStyle(
                                  fontSize: 12,
                                  letterSpacing: 2.2,
                                  fontWeight: FontWeight.w700,
                                  color: c.accent,
                                )),
                            const SizedBox(height: 8),
                            Text(
                              'Create your Prism account',
                              style: TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.5,
                                color: c.ink,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text('Private conversations. Simply connected.',
                                style: TextStyle(fontSize: 14, color: c.muted)),
                            const SizedBox(height: 24),
                            PrismField(
                              label: 'Username',
                              hint: 'Choose a username',
                              controller: _username,
                              prefixIcon: Icons.alternate_email,
                              textInputAction: TextInputAction.next,
                              validator: (v) {
                                final s = v?.trim() ?? '';
                                if (s.length < 3) return 'At least 3 characters';
                                if (s.contains(' ')) return 'No spaces allowed';
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),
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
                            const SizedBox(height: 16),
                            PrismField(
                              label: 'Password',
                              hint: 'Create a password',
                              controller: _password,
                              isPassword: true,
                              textInputAction: TextInputAction.next,
                              validator: (v) => (v == null || v.length < 6)
                                  ? 'At least 6 characters'
                                  : null,
                            ),
                            const SizedBox(height: 16),
                            PrismField(
                              label: 'Confirm password',
                              hint: 'Re-enter your password',
                              controller: _confirm,
                              isPassword: true,
                              textInputAction: TextInputAction.done,
                              onSubmitted: (_) => _create(),
                              validator: (v) => v != _password.text
                                  ? 'Passwords do not match'
                                  : null,
                            ),
                            const SizedBox(height: 24),
                            GradientButton(
                              label: 'Create account',
                              loading: _loading,
                              onPressed: _create,
                            ),
                            const SizedBox(height: 22),
                            const OrDivider(text: 'or sign up with'),
                            const SizedBox(height: 16),
                            SocialButtons(
                              onTap: (p) =>
                                  showComingSoon(context, '$p sign-up'),
                            ),
                            const SizedBox(height: 22),
                            Center(
                              child: Wrap(
                                alignment: WrapAlignment.center,
                                children: [
                                  Text('Already have an account? ',
                                      style: TextStyle(
                                          fontSize: 14, color: c.muted)),
                                  GestureDetector(
                                    onTap: () => Navigator.of(context).pop(),
                                    child: Text('Sign in',
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: c.accent,
                                        )),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                            Center(
                              child: Text(
                                "By creating an account, you agree to Prism's Terms of Service and Privacy Policy.",
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 11, color: c.faint),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    const _Highlights(),
                    const SizedBox(height: 16),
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

/// Private · Simple · Human (from the right-hand panel on the web page)
class _Highlights extends StatelessWidget {
  const _Highlights();

  @override
  Widget build(BuildContext context) {
    final c = PrismColors.of(context);
    Widget item(String title, String sub) => Expanded(
          child: Column(
            children: [
              Text(title,
                  style: TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w700, color: c.ink)),
              const SizedBox(height: 2),
              Text(sub, style: TextStyle(fontSize: 11, color: c.faint)),
            ],
          ),
        );
    return Row(
      children: [
        item('Private', 'By design'),
        item('Simple', 'To connect'),
        item('Human', 'First'),
      ],
    );
  }
}
