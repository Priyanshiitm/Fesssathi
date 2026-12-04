import 'package:flutter/material.dart';

import 'core/store.dart';
import 'core/theme.dart';
import 'screens/home.dart';
import 'screens/onboarding.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await store.load();
  runApp(const FeeSaathiApp());
}

class FeeSaathiApp extends StatelessWidget {
  const FeeSaathiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => MaterialApp(
        title: 'FeeSaathi',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        home: store.onboarded ? const HomeShell() : const OnboardingScreen(),
      ),
    );
  }
}
