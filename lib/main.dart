import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'firebase_options.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'services/app_settings.dart';
import 'services/auth_service.dart';
import 'services/connectivity_service.dart';
import 'services/message_service.dart';
import 'utils/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Connect to the offline-chat Firebase project.
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Load saved theme/settings and the logged-in user before showing anything.
  await AppSettings.instance.load();
  await AuthService.instance.loadSavedUser();
  await ConnectivityService.instance.init();
  if (AuthService.instance.isLoggedIn) {
    await MessageService.instance.start();
  }

  runApp(PrismApp(startLoggedIn: AuthService.instance.isLoggedIn));
}

class PrismApp extends StatelessWidget {
  final bool startLoggedIn;
  const PrismApp({super.key, required this.startLoggedIn});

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
        // Logged in before? Open straight to the chats.
        home: startLoggedIn ? const HomeScreen() : const LoginScreen(),
      ),
    );
  }
}
