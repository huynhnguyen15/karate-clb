import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'dojo_mark.dart';

/// Logo CLB. Web dùng ảnh KAVIJA Akabane; iOS/Android giữ DojoMark.
class ClubLogo extends StatelessWidget {
  final double height;
  final double patchSize;
  final double beltWidth;

  const ClubLogo({
    super.key,
    this.height = 96,
    this.patchSize = 72,
    this.beltWidth = 120,
  });

  static const assetPath = 'assets/images/kavija_akabane.png';
  static const semanticLabel = 'Logo KAVIJA Karatedo Akabane';

  @override
  Widget build(BuildContext context) {
    if (kIsWeb) {
      return Image.asset(
        assetPath,
        height: height,
        semanticLabel: semanticLabel,
      );
    }
    return DojoMark(patchSize: patchSize, beltWidth: beltWidth);
  }
}
