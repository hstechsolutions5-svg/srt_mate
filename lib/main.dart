import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:srt_mate/views/onboarding_screen.dart';
import 'theme/huzentra_theme.dart';
import 'views/home_screen.dart';

Future <void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = SharedPreferencesAsync();
  final hasSeenOnboarding = await prefs.getBool(OnboardingScreen.completedKey) ?? false;

  runApp(MyApp(showOnboarding: !hasSeenOnboarding));
}

class MyApp extends StatelessWidget {
  final bool showOnboarding;
  const MyApp({super.key, required this.showOnboarding});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SRT Mate — Huzentra Technologies',
      theme: HuzentraTheme.light(),
      home: showOnboarding ? const OnboardingScreen() :  const HomeScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}