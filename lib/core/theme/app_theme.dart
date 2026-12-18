import 'package:flutter/material.dart';

final appTheme = ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1565C0)),
  inputDecorationTheme: const InputDecorationTheme(
    filled: true,
  ),
  // Vạch đai đen dưới mọi AppBar — nhận ra dojo mà không đổi màu seed.
  appBarTheme: const AppBarTheme(
    shape: Border(
      bottom: BorderSide(color: Color(0xFF1A1A1A), width: 3),
    ),
  ),
);
