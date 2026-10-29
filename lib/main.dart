import 'package:flutter/material.dart';
import 'screens/login_screen.dart';
import 'services/app_settings.dart';
import 'utils/app_theme.dart';

void main() => runApp(const PrismApp());

class PrismApp extends StatelessWidget {
  const PrismApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Rebuilds when the theme is changed in Profile → Appearance.
    return ListenableBuilder(
      listenable: AppSettings.instance,
      builder: (context, _) => MaterialApp(
        title: 'Prism',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: AppSettings.instance.themeMode,
        home: const LoginScreen(),
      ),
    );
  }
}
