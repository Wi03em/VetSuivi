import 'package:material_ui/material_ui.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:firebase_app_check/firebase_app_check.dart';

import 'firebase_options.dart';
import 'core/app_shell.dart';
import 'core/services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialisation Firebase
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  await FirebaseAppCheck.instance.activate(
    providerAndroid: const AndroidDebugProvider(),
  );

  // Authentification anonyme pour les tests

  if (FirebaseAuth.instance.currentUser == null) {
    await FirebaseAuth.instance.signInAnonymously();
  }

  // Initialisation des notifications locales
  await NotificationService.instance.initialize();

  // Demande de permission pour afficher les notifications
  await NotificationService.instance.requestPermissions();

  runApp(const VetSuiviApp());
}

class VetSuiviApp extends StatelessWidget {
  const VetSuiviApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'VetSuivi',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF168C80)),
        scaffoldBackgroundColor: const Color(0xFFF5F8F7),
        useMaterial3: true,
      ),
      home: const AppShell(),
    );
  }
}
