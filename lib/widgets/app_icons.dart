// The icon set, copied path-for-path from the design.
// These are NOT Material icons. Material icons have a different weight and
// corner radius, and swapping them is the fastest way to make a screen look
// like a different app.
//
// Needs one dependency:  flutter_svg: ^2.0.9
// Usage:  AppIcon(OmranIcons.kitchen)   or   AppSectionIcon(OmranIcons.kitchen)

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../core/theme/theme.dart';

abstract final class OmranIcons {
  static const back = "<path d='M9 5l7 7-7 7'/>";
  static const home = "<circle cx='12' cy='12' r='7.2'/><circle cx='12' cy='12' r='2.6'/>";
  static const house = "<path d='M4 11l8-7 8 7'/><path d='M6 10v10h12V10'/>";
  static const plus = "<path d='M12 5v14M5 12h14'/>";
  static const minus = "<path d='M5 12h14'/>";
  static const kitchen = "<path d='M3 9h18v11H3z'/><path d='M6 9V5h12v4'/><path d='M9 13h6'/>";
  static const bed = "<path d='M3 18v-6h18v6'/><path d='M3 12V8h8v4'/><circle cx='6.5' cy='10' r='1.6'/><path d='M3 18v2M21 18v2'/>";
  static const sofa = "<path d='M4 12V8a2 2 0 012-2h12a2 2 0 012 2v4'/><path d='M2 12h20v6H2z'/><path d='M5 18v2M19 18v2'/>";
  static const chair = "<path d='M6 10V5h12v5'/><path d='M4 10h16v6H4z'/><path d='M6 16v4M18 16v4'/>";
  static const closet = "<path d='M5 4h14v16H5z'/><path d='M12 4v16'/><path d='M9.4 11v2M14.6 11v2'/>";
  static const bunk = "<path d='M3 18v-7h18v7'/><path d='M3 11V8h8v3'/><path d='M3 14h18'/><path d='M3 18v2M21 18v2'/>";
  static const table = "<path d='M3 10h18'/><path d='M6 10v9M18 10v9'/><path d='M8 4v6M16 4v6'/>";
  static const tv = "<rect x='3' y='5' width='18' height='12' rx='2'/><path d='M8 21h8'/><path d='M12 17v4'/>";
  static const image = "<rect x='3' y='5' width='18' height='14' rx='2'/><circle cx='8.5' cy='10' r='1.4'/><path d='M4 17l5-4 4 3 3-2 4 3'/>";
  static const upload = "<path d='M12 16V5'/><path d='M8 9l4-4 4 4'/><path d='M4 16v3h16v-3'/>";
  static const list = "<path d='M8 7h12M8 12h12M8 17h12'/><circle cx='4' cy='7' r='1'/><circle cx='4' cy='12' r='1'/><circle cx='4' cy='17' r='1'/>";
  static const alert = "<path d='M12 4l8 15H4z'/><path d='M12 10v4'/><circle cx='12' cy='17' r='.6'/>";
  static const check = "<path d='M5 12l5 5 9-10'/>";
  static const lock = "<rect x='5' y='10' width='14' height='10' rx='2'/><path d='M8 10V7a4 4 0 018 0v3'/>";
  static const mail = "<rect x='3' y='6' width='18' height='12' rx='2'/><path d='M4 8l8 5 8-5'/>";
  static const camera = "<path d='M4 8h3l2-2h6l2 2h3v11H4z'/><circle cx='12' cy='13' r='3.2'/>";
  static const ruler = "<path d='M3 9h18v6H3z'/><path d='M7 9v3M11 9v3M15 9v3M19 9v3'/>";
  static const money = "<circle cx='12' cy='12' r='8'/><path d='M12 8v8M9.5 10h4a1.8 1.8 0 010 3.6h-4'/>";
  static const info = "<circle cx='12' cy='12' r='8'/><path d='M12 11v5'/><circle cx='12' cy='8' r='.6'/>";
  static const search = "<circle cx='11' cy='11' r='6'/><path d='M16 16l4.5 4.5'/>";
  static const palette = "<circle cx='12' cy='12' r='8'/><circle cx='9' cy='10' r='1'/><circle cx='15' cy='9' r='1'/><circle cx='8' cy='15' r='1'/><circle cx='14' cy='14' r='1'/>";
  static const video = "<rect x='3' y='6' width='18' height='12' rx='2'/><path d='M10 9.5l5 2.5-5 2.5z'/>";
}

/// An icon drawn from the design's own paths, at the design's stroke weight.
class AppIcon extends StatelessWidget {
  const AppIcon(
    this.paths, {
    super.key,
    this.size = 16,
    this.color = AppColors.accent,
    this.strokeWidth = 1.7,
  });

  final String paths;
  final double size;
  final Color color;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.string(
      "<svg viewBox='0 0 24 24' fill='none' stroke='${_hex(color)}' "
      "stroke-width='$strokeWidth' stroke-linecap='round' stroke-linejoin='round'>"
      "$paths</svg>",
      width: size,
      height: size,
    );
  }
}

/// 30x30 rounded square holding the icon, as on the section cards.
class AppSectionIcon extends StatelessWidget {
  const AppSectionIcon(this.paths, {super.key});

  final String paths;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: AppSize.iconSquare,
      height: AppSize.iconSquare,
      decoration: BoxDecoration(
        color: AppColors.chip,
        borderRadius: BorderRadius.circular(AppRadius.iconSquare),
        border: Border.all(color: AppColors.iconSquareBorder),
      ),
      child: Center(child: AppIcon(paths, size: AppIconSize.md)),
    );
  }
}

String _hex(Color c) {
  final v = c.toARGB32();
  return '#${(v & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
}
