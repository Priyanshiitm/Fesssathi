import 'package:flutter/material.dart';

const kRed = Color(0xFFA8201A);
const kRedDark = Color(0xFF7E1712);
const kGold = Color(0xFFF0A81C);
const kGreen = Color(0xFF1F6F5C);

ThemeData buildTheme(Brightness b) {
  final scheme = ColorScheme.fromSeed(seedColor: kRed, brightness: b, primary: b == Brightness.light ? kRed : null);
  return ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    brightness: b,
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      filled: true,
      fillColor: scheme.surfaceContainerHighest.withValues(alpha: 0.35),
    ),
    appBarTheme: const AppBarTheme(centerTitle: false),
  );
}
