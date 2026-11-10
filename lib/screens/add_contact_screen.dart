import 'package:flutter/material.dart';
import '../data/local_db.dart';
import '../models/contact.dart';
import '../services/auth_service.dart';
import '../utils/app_theme.dart';
import '../widgets/prism_widgets.dart';

/// Add a person by name + email. Returns the saved [Contact] (or null).
class AddContactScreen extends StatefulWidget {
  const AddContactScreen({super.key});

  @override
  State<AddContactScreen> createState() => _AddContactScreenState();
}

class _AddContactScreenState extends State<AddContactScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final email = _email.text.trim().toLowerCase();
      final id = await AuthService.instance.lookupUserId(email);
      final contact = Contact(
        id: id,
        name: _name.text.trim(),
        email: email,
        addedAt: DateTime.now().millisecondsSinceEpoch,
      );
      await LocalDb.instance.saveContact(contact);
      if (!mounted) return;
      Navigator.of(context).pop(contact);
    } on AuthException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = PrismColors.of(context);
    final myEmail = AuthService.instance.currentUser?.email.toLowerCase();

    return SettingsScaffold(
      title: 'Add contact',
      subtitle: 'Find someone on Prism by their email',
      children: [
        const SizedBox(height: 12),
        PrismCard(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                PrismField(
                  label: 'Name',
                  hint: 'e.g. Rahul Sharma',
                  controller: _name,
                  prefixIcon: Icons.person_outline,
                  textInputAction: TextInputAction.next,
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Enter a name'
                      : null,
                ),
                const SizedBox(height: 16),
                PrismField(
                  label: 'Email',
                  hint: 'their Prism email',
                  controller: _email,
                  prefixIcon: Icons.alternate_email,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _save(),
                  validator: (v) {
                    final s = v?.trim().toLowerCase() ?? '';
                    if (!s.contains('@')) return 'Enter a valid email';
                    if (s == myEmail) return "That's your own email";
                    return null;
                  },
                ),
                const SizedBox(height: 24),
                GradientButton(
                  label: 'Save contact',
                  loading: _saving,
                  onPressed: _save,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          'Use the email they sign in to Prism with, so your messages reach the right person.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12, color: c.muted),
        ),
      ],
    );
  }
}
