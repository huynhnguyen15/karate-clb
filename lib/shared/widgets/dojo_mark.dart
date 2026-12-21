import 'package:flutter/material.dart';

/// Võ phục trắng + đai đen. Dùng ở đầu màn hình, không thay nội dung nghiệp vụ.
class DojoMark extends StatelessWidget {
  final double patchSize;
  final double beltWidth;

  const DojoMark({super.key, this.patchSize = 72, this.beltWidth = 120});

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return ExcludeSemantics(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: patchSize,
            height: patchSize,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFF1A1A1A), width: 2),
            ),
            child: Icon(
              Icons.sports_martial_arts,
              size: patchSize * 0.5,
              color: primary,
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(width: beltWidth, height: 14, child: const ObiStripe()),
        ],
      ),
    );
  }
}

/// Một vạch đai đen, nút thắt ở giữa.
class ObiStripe extends StatelessWidget {
  const ObiStripe({super.key});

  @override
  Widget build(BuildContext context) {
    return const CustomPaint(
      painter: _ObiPainter(),
      child: SizedBox.expand(),
    );
  }
}

class _ObiPainter extends CustomPainter {
  const _ObiPainter();

  static const _belt = Color(0xFF1A1A1A);
  static const _knot = Color(0xFF3D3D3D);

  @override
  void paint(Canvas canvas, Size size) {
    final beltHeight = size.height * 0.46;
    final beltTop = (size.height - beltHeight) / 2;
    final beltPaint = Paint()..color = _belt;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, beltTop, size.width, beltHeight),
        const Radius.circular(2),
      ),
      beltPaint,
    );

    final knotWidth = size.height * 0.85;
    final knotRect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: knotWidth,
      height: size.height * 0.92,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(knotRect, const Radius.circular(2)),
      Paint()..color = _knot,
    );
    canvas.drawLine(
      Offset(size.width / 2, knotRect.top + 1),
      Offset(size.width / 2, knotRect.bottom - 1),
      Paint()
        ..color = const Color(0xFF111111)
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
