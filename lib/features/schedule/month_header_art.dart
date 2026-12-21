import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Seasonal picture used as the calendar header background. One scene per month.
class MonthHeaderArt extends StatelessWidget {
  final int month;

  const MonthHeaderArt({super.key, required this.month});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _MonthArtPainter(month),
    );
  }
}

class _MonthArtPainter extends CustomPainter {
  final int month;

  _MonthArtPainter(this.month);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = _background);
    const sceneWidth = 108.0;
    const sceneHeight = 70.0;
    final scale = size.height / sceneHeight;
    canvas.save();
    canvas.translate(size.width - sceneWidth * scale - 40, 0);
    canvas.scale(scale);
    switch (month) {
      case 1:
        _january(canvas);
      case 2:
        _february(canvas);
      case 3:
        _march(canvas);
      case 4:
        _april(canvas);
      case 5:
        _may(canvas);
      case 6:
        _june(canvas);
      case 7:
        _july(canvas);
      case 8:
        _august(canvas);
      case 9:
        _september(canvas);
      case 10:
        _october(canvas);
      case 11:
        _november(canvas);
      default:
        _december(canvas);
    }
    canvas.restore();
  }

  Color get _background {
    const tints = [
      Color(0xFFFFE082),
      Color(0xFFF8BBD0),
      Color(0xFFC8E6C9),
      Color(0xFFF8BBD0),
      Color(0xFFBBDEFB),
      Color(0xFFB3E5FC),
      Color(0xFF1A237E),
      Color(0xFFFFF3E0),
      Color(0xFF0D1B3E),
      Color(0xFFC5E1A5),
      Color(0xFFFFF8E1),
      Color(0xFFE3F2FD),
    ];
    final tint = tints[(month - 1).clamp(0, 11)];
    if (month == 7 || month == 9) return tint;
    return Color.alphaBlend(tint.withValues(alpha: 0.72), Colors.white);
  }

  void _january(Canvas canvas) {
    _burst(canvas, const Offset(24, 28), const Color(0xFFFFC107), 15);
    _burst(canvas, const Offset(42, 16), const Color(0xFFFF7043), 8);
    _envelope(canvas, const Offset(52, 22));
    _blossom(canvas, const Offset(90, 30), const Color(0xFFF48FB1), 8);
    canvas.drawLine(
      const Offset(90, 38),
      const Offset(86, 54),
      Paint()
        ..color = const Color(0xFF8D6E63)
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round,
    );
  }

  void _february(Canvas canvas) {
    canvas.drawLine(
      const Offset(8, 50),
      const Offset(36, 28),
      Paint()
        ..color = const Color(0xFF8D6E63)
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round,
    );
    _blossom(canvas, const Offset(16, 46), const Color(0xFFF48FB1), 6);
    _blossom(canvas, const Offset(28, 34), const Color(0xFFEC407A), 6);
    _blossom(canvas, const Offset(36, 24), const Color(0xFFF8BBD0), 5);
    _heart(canvas, const Offset(68, 36), 16, const Color(0xFFE53935));
    _heart(canvas, const Offset(90, 28), 9, const Color(0xFFF06292));
  }

  void _march(Canvas canvas) {
    _stem(canvas, const Offset(22, 54), 26);
    _blossom(canvas, const Offset(22, 26), const Color(0xFFFFEE58), 8);
    _stem(canvas, const Offset(40, 54), 18);
    _blossom(canvas, const Offset(40, 34), const Color(0xFF81C784), 6);
    _butterfly(canvas, const Offset(72, 30));
    _stem(canvas, const Offset(92, 54), 22);
    _blossom(canvas, const Offset(92, 30), const Color(0xFFF48FB1), 7);
  }

  void _april(Canvas canvas) {
    canvas.drawLine(
      const Offset(6, 48),
      const Offset(100, 22),
      Paint()
        ..color = const Color(0xFF8D6E63)
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );
    for (final spot in const [
      Offset(18, 44),
      Offset(34, 36),
      Offset(50, 40),
      Offset(66, 30),
      Offset(82, 28),
      Offset(96, 22),
    ]) {
      _blossom(canvas, spot, const Color(0xFFF8BBD0), 7);
    }
    for (final petal in const [Offset(28, 18), Offset(58, 16), Offset(74, 48)]) {
      canvas.drawCircle(petal, 2.2, Paint()..color = const Color(0xFFF48FB1));
    }
  }

  void _may(Canvas canvas) {
    canvas.drawLine(
      const Offset(16, 10),
      const Offset(16, 58),
      Paint()
        ..color = const Color(0xFF546E7A)
        ..strokeWidth = 2,
    );
    canvas.drawCircle(const Offset(16, 12), 4, Paint()..color = const Color(0xFFFFD54F));
    _carp(canvas, const Offset(48, 24), const Color(0xFF1E88E5), 34);
    _carp(canvas, const Offset(58, 44), const Color(0xFFE53935), 28);
  }

  void _june(Canvas canvas) {
    final cloud = Paint()..color = const Color(0xFF90A4AE);
    canvas.drawCircle(const Offset(28, 20), 8, cloud);
    canvas.drawCircle(const Offset(40, 16), 10, cloud);
    canvas.drawCircle(const Offset(52, 20), 8, cloud);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(20, 20, 40, 10),
        const Radius.circular(6),
      ),
      cloud,
    );
    final rain = Paint()
      ..color = const Color(0xFF1565C0)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    for (final x in [26.0, 36.0, 46.0]) {
      canvas.drawLine(Offset(x, 34), Offset(x - 3, 44), rain);
    }
    _blossom(canvas, const Offset(78, 40), const Color(0xFF7E57C2), 9);
    _blossom(canvas, const Offset(92, 46), const Color(0xFF5C6BC0), 7);
    _blossom(canvas, const Offset(84, 52), const Color(0xFF42A5F5), 6);
  }

  void _july(Canvas canvas) {
    _burst(canvas, const Offset(28, 28), const Color(0xFFFFD54F), 16);
    _burst(canvas, const Offset(62, 22), const Color(0xFFFF7043), 12);
    _burst(canvas, const Offset(84, 40), const Color(0xFF80DEEA), 14);
  }

  void _august(Canvas canvas) {
    final sun = Paint()..color = const Color(0xFFFFB300);
    canvas.drawCircle(const Offset(28, 30), 12, sun);
    final ray = Paint()
      ..color = const Color(0xFFFFB300)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 8; i++) {
      final a = i * math.pi / 4;
      canvas.drawLine(
        Offset(28 + math.cos(a) * 15, 30 + math.sin(a) * 15),
        Offset(28 + math.cos(a) * 20, 30 + math.sin(a) * 20),
        ray,
      );
    }
    canvas.drawArc(
      const Rect.fromLTWH(58, 24, 36, 36),
      math.pi,
      math.pi,
      true,
      Paint()..color = const Color(0xFF43A047),
    );
    canvas.drawArc(
      const Rect.fromLTWH(62, 30, 28, 28),
      math.pi,
      math.pi,
      true,
      Paint()..color = const Color(0xFFE53935),
    );
    canvas.drawCircle(const Offset(70, 42), 1.4, Paint()..color = const Color(0xFF263238));
    canvas.drawCircle(const Offset(78, 40), 1.4, Paint()..color = const Color(0xFF263238));
    canvas.drawCircle(const Offset(84, 44), 1.4, Paint()..color = const Color(0xFF263238));
  }

  void _september(Canvas canvas) {
    canvas.drawCircle(const Offset(40, 34), 16, Paint()..color = const Color(0xFFFFF59D));
    canvas.drawCircle(const Offset(46, 30), 12, Paint()..color = const Color(0xFF0D1B3E));
    _star(canvas, const Offset(78, 20), 5, const Color(0xFFFFF59D));
    _star(canvas, const Offset(92, 34), 3.5, const Color(0xFFFFF59D));
    _star(canvas, const Offset(80, 48), 3, const Color(0xFFFFF59D));
    final grass = Paint()
      ..color = const Color(0xFFD7CCC8)
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(18, 56), const Offset(18, 40), grass);
    canvas.drawLine(const Offset(18, 44), const Offset(12, 36), grass);
    canvas.drawLine(const Offset(18, 44), const Offset(24, 36), grass);
  }

  void _october(Canvas canvas) {
    canvas.drawLine(
      const Offset(8, 52),
      const Offset(98, 28),
      Paint()
        ..color = const Color(0xFF6D4C41)
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round,
    );
    _fatLeaf(canvas, const Offset(30, 34), const Color(0xFFE53935), -0.5);
    _fatLeaf(canvas, const Offset(56, 28), const Color(0xFFFF6D00), 0.4);
    _fatLeaf(canvas, const Offset(82, 38), const Color(0xFFFFC107), -0.2);
  }

  void _november(Canvas canvas) {
    canvas.drawLine(
      const Offset(10, 36),
      const Offset(98, 36),
      Paint()
        ..color = const Color(0xFF6D4C41)
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round,
    );
    for (final x in [28.0, 52.0, 78.0]) {
      canvas.drawCircle(Offset(x, 46), 8, Paint()..color = const Color(0xFFFF6D00));
      final leaf = Path()
        ..moveTo(x, 36)
        ..lineTo(x - 5, 40)
        ..lineTo(x, 38)
        ..lineTo(x + 5, 40)
        ..close();
      canvas.drawPath(leaf, Paint()..color = const Color(0xFF43A047));
    }
    _ginkgo(canvas, const Offset(96, 22));
  }

  void _december(Canvas canvas) {
    final snow = Paint()..color = const Color(0xFF8EC5F0);
    for (final flake in const [
      Offset(8, 14),
      Offset(30, 10),
      Offset(48, 16),
      Offset(70, 12),
      Offset(96, 18),
    ]) {
      canvas.drawCircle(flake, 1.5, snow);
    }
    canvas.drawRect(
      const Rect.fromLTWH(22, 48, 6, 10),
      Paint()..color = const Color(0xFF8D6E63),
    );
    canvas.drawPath(
      Path()
        ..moveTo(25, 16)
        ..lineTo(10, 50)
        ..lineTo(40, 50)
        ..close(),
      Paint()..color = const Color(0xFF2E7D32),
    );
    canvas.drawCircle(const Offset(25, 14), 3, Paint()..color = const Color(0xFFFFD54F));

    final white = Paint()..color = Colors.white;
    final outline = Paint()
      ..color = const Color(0xFF90A4AE)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawCircle(const Offset(62, 46), 8, white);
    canvas.drawCircle(const Offset(62, 46), 8, outline);
    canvas.drawCircle(const Offset(62, 32), 6, white);
    canvas.drawCircle(const Offset(62, 32), 6, outline);
    canvas.drawCircle(const Offset(64, 32), 1.2, Paint()..color = const Color(0xFFFF8A65));

    final hat = Paint()..color = const Color(0xFFE53935);
    canvas.drawRect(const Rect.fromLTWH(78, 28, 18, 4), hat);
    canvas.drawPath(
      Path()
        ..moveTo(82, 28)
        ..lineTo(96, 28)
        ..lineTo(90, 14)
        ..close(),
      hat,
    );
    canvas.drawCircle(const Offset(90, 13), 2.5, white);
    canvas.drawCircle(const Offset(88, 40), 7, white);
    canvas.drawCircle(const Offset(88, 40), 7, outline);
  }

  void _burst(Canvas canvas, Offset o, Color color, double radius) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(o, radius * 0.28, Paint()..color = color);
    for (var i = 0; i < 8; i++) {
      final a = i * math.pi / 4;
      canvas.drawLine(
        o + Offset(math.cos(a) * radius * 0.4, math.sin(a) * radius * 0.4),
        o + Offset(math.cos(a) * radius, math.sin(a) * radius),
        paint,
      );
    }
  }

  void _envelope(Canvas canvas, Offset o) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(o.dx, o.dy, 24, 30),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0xFFE53935),
    );
    canvas.drawCircle(o + const Offset(12, 13), 5, Paint()..color = const Color(0xFFFFD54F));
  }

  void _blossom(Canvas canvas, Offset o, Color color, double radius) {
    final paint = Paint()..color = color;
    for (var i = 0; i < 5; i++) {
      final a = -math.pi / 2 + i * 2 * math.pi / 5;
      canvas.drawCircle(
        o + Offset(math.cos(a) * radius * 0.55, math.sin(a) * radius * 0.55),
        radius * 0.48,
        paint,
      );
    }
    canvas.drawCircle(o, radius * 0.28, Paint()..color = const Color(0xFFFFF59D));
  }

  void _heart(Canvas canvas, Offset o, double size, Color color) {
    final path = Path()
      ..moveTo(o.dx, o.dy + size * 0.35)
      ..cubicTo(
        o.dx - size, o.dy - size * 0.15,
        o.dx - size * 0.35, o.dy - size * 0.95,
        o.dx, o.dy - size * 0.35,
      )
      ..cubicTo(
        o.dx + size * 0.35, o.dy - size * 0.95,
        o.dx + size, o.dy - size * 0.15,
        o.dx, o.dy + size * 0.35,
      )
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  void _stem(Canvas canvas, Offset base, double height) {
    canvas.drawLine(
      base,
      base + Offset(0, -height),
      Paint()
        ..color = const Color(0xFF43A047)
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round,
    );
  }

  void _butterfly(Canvas canvas, Offset o) {
    final wing = Paint()..color = const Color(0xFFFFB300);
    canvas.drawOval(Rect.fromCenter(center: o + const Offset(-8, -4), width: 14, height: 10), wing);
    canvas.drawOval(Rect.fromCenter(center: o + const Offset(8, -4), width: 14, height: 10), wing);
    final lower = Paint()..color = const Color(0xFFFF8F00);
    canvas.drawOval(Rect.fromCenter(center: o + const Offset(-7, 5), width: 12, height: 9), lower);
    canvas.drawOval(Rect.fromCenter(center: o + const Offset(7, 5), width: 12, height: 9), lower);
    canvas.drawLine(
      o + const Offset(0, -8),
      o + const Offset(0, 8),
      Paint()
        ..color = const Color(0xFF5D4037)
        ..strokeWidth = 1.6,
    );
  }

  void _carp(Canvas canvas, Offset o, Color color, double length) {
    canvas.drawOval(
      Rect.fromCenter(center: o, width: length, height: length * 0.42),
      Paint()..color = color,
    );
    final tail = Path()
      ..moveTo(o.dx - length * 0.42, o.dy)
      ..lineTo(o.dx - length * 0.68, o.dy - length * 0.22)
      ..lineTo(o.dx - length * 0.68, o.dy + length * 0.22)
      ..close();
    canvas.drawPath(tail, Paint()..color = color);
    canvas.drawCircle(
      o + Offset(length * 0.22, -length * 0.04),
      1.6,
      Paint()..color = Colors.white,
    );
  }

  void _star(Canvas canvas, Offset o, double radius, Color color) {
    final path = Path();
    for (var i = 0; i < 5; i++) {
      final a = -math.pi / 2 + i * 4 * math.pi / 5;
      final p = o + Offset(math.cos(a) * radius, math.sin(a) * radius);
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = color);
  }

  void _fatLeaf(Canvas canvas, Offset o, Color color, double rotation) {
    canvas.save();
    canvas.translate(o.dx, o.dy);
    canvas.rotate(rotation);
    final path = Path()
      ..moveTo(0, -14)
      ..quadraticBezierTo(-12, -4, 0, 8)
      ..quadraticBezierTo(12, -4, 0, -14)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
    canvas.drawLine(
      const Offset(0, -8),
      const Offset(0, 6),
      Paint()
        ..color = const Color(0xFFFFF8E1).withValues(alpha: 0.7)
        ..strokeWidth = 1.2,
    );
    canvas.restore();
  }

  void _ginkgo(Canvas canvas, Offset o) {
    final path = Path()
      ..moveTo(o.dx, o.dy + 8)
      ..quadraticBezierTo(o.dx - 8, o.dy + 2, o.dx - 7, o.dy - 6)
      ..quadraticBezierTo(o.dx, o.dy - 2, o.dx, o.dy - 8)
      ..quadraticBezierTo(o.dx, o.dy - 2, o.dx + 7, o.dy - 6)
      ..quadraticBezierTo(o.dx + 8, o.dy + 2, o.dx, o.dy + 8)
      ..close();
    canvas.drawPath(path, Paint()..color = const Color(0xFFFFD600));
  }

  @override
  bool shouldRepaint(covariant _MonthArtPainter oldDelegate) => oldDelegate.month != month;
}
