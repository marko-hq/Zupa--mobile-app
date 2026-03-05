import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';

enum ZupaLogoVariant { icon, wordmark, iconWordmark }

class ZupaLogo extends StatelessWidget {
  final ZupaLogoVariant variant;
  final Color color;
  final double iconSize;
  final double fontSize;

  const ZupaLogo({
    super.key,
    this.variant = ZupaLogoVariant.iconWordmark,
    this.color = Colors.white,
    this.iconSize = 28,
    this.fontSize = 40,
  });

  @override
  Widget build(BuildContext context) {
    final zbolt = SvgPicture.asset(
      'assets/images/zupa_z_bolt.svg',
      width: iconSize * 0.79, // 22/28 ratio
      height: iconSize,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
    );

    final upa = Text(
      'UPA',
      style: GoogleFonts.barlow(
        fontWeight: FontWeight.w700,
        fontSize: fontSize,
        letterSpacing: 3,
        color: color,
        height: 1,
      ),
    );

    switch (variant) {
      case ZupaLogoVariant.icon:
        return zbolt;
      case ZupaLogoVariant.wordmark:
        return upa;
      case ZupaLogoVariant.iconWordmark:
        return Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [zbolt, const SizedBox(width: 4), upa],
        );
    }
  }
}
