import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'package:flutter/material.dart';
import 'core/app_theme.dart';
import 'screens/welcome_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const TarunaSmartCanteen());
}

class TarunaSmartCanteen extends StatelessWidget {
  const TarunaSmartCanteen({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Taruna Smart Canteen',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const WelcomeScreen(),
    );
  }
}
