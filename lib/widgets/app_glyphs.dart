import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import 'app_icons.dart';

/// كل أيقونة lucide في التطبيق بتيجي من هنا، بوزن واحد ٣٠٠.
///
/// ٣٠٠ = سُمك ١.٥ على شبكة ٢٤، أقرب وزن لسُمك أيقونات عمران (١.٦). تغيير
/// الوزن بيحصل في السطور دي وبس.
abstract final class AppGlyphs {
  static const IconData back = LucideIcons300.chevronLeftDir;
  static const IconData pay = LucideIcons300.creditCard;
  static const IconData receipt = LucideIcons300.receipt;
  static const IconData warranty = LucideIcons300.shieldCheck;
  static const IconData download = LucideIcons300.download;
  static const IconData share = LucideIcons300.share2;
}

/// أيقونة الشاشات: يا إما من طقم عمران (SVG بسُمكه) يا إما من lucide.
@immutable
class AppGlyph {
  const AppGlyph.svg(this.paths) : icon = null;

  const AppGlyph.lucide(this.icon) : paths = null;

  final String? paths;
  final IconData? icon;

  Widget build({required double size, required Color color}) => paths != null
      ? AppIcon(paths!, size: size, color: color, strokeWidth: 1.6)
      : Icon(icon, size: size, color: color);
}
