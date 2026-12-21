import 'package:flutter/material.dart';

/// Token màu, chữ, khoảng cách và bo góc của giao diện KAVIJA.
/// Màn hình lấy màu từ đây, không rải hex.
abstract final class AppTokens {
  static const Color primary = Color(0xFFC8102E);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color ink = Color(0xFF1C1917);
  static const Color ink2 = Color(0xFF57534E);
  static const Color muted = Color(0xFFA8A29E);
  static const Color paper = Color(0xFFFAF7F2);
  static const Color card = Color(0xFFFFFFFF);
  static const Color line = Color(0xFFE7E2DA);
  static const Color redSoft = Color(0xFFFBE9EC);
  static const Color warning = Color(0xFFB45309);
  static const Color warningSoft = Color(0xFFFFF4E5);
  static const Color danger = Color(0xFFC8102E);
  static const Color noteInk = Color(0xFF7F1D1D);
  static const Color otherMonth = Color(0xFFD6D3D1);
  static const Color overlay = Color(0x731C1917);

  static const double radiusField = 14;
  static const double radiusButton = 14;
  static const double radiusCard = 16;
  static const double radiusCardLg = 18;
  static const double radiusIconBox = 8;
  static const double fieldHeight = 50;
  static const double buttonHeight = 52;
  static const double minTap = 44;
  static const double fieldBorderWidth = 1.5;
  static const double wideBreakpoint = 900;
  static const double formMaxWidth = 480;
  static const double drawerWidth = 292;
  static const double persistentDrawerWidth = 250;

  static const double titleScreen = 20;
  static const double titleCard = 16;
  static const double titleCardSm = 15;
  static const double body = 15;
  static const double bodySm = 14;
  static const double caption = 13;
  static const double captionSm = 12;
  static const double chipTime = 10.5;

  static Color onClubColor(Color color) =>
      color.computeLuminance() > 0.4 ? ink : onPrimary;
}
