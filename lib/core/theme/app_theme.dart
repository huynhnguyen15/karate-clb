import 'package:flutter/material.dart';

/// Nhãn trạng thái đã duyệt (ảnh mẫu): nền cam nhạt, chữ nâu cam.
const kApprovedStatusChipBackground = Color(0xFFFFF0D6);
const kApprovedStatusChipForeground = Color(0xFF8A4B00);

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
