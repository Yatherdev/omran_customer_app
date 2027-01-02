import 'package:flutter/material.dart';
import 'app_icons.dart';
import '../core/theme/theme.dart';
import 'selectable_card.dart';

/// One card in the section grid: 1.5px border, radius 14, white; the chosen one
/// takes a walnut border and #F7F2EB fill. A flat 30×30 icon square at the top
/// center, then the name, then the caption — both centered under the icon, so
/// the card reads as one block. Two columns, 8px gap. Never a Material Card: it
/// brings its own elevation and radius and the grid stops matching.
class AppSectionCard extends StatelessWidget {
  const AppSectionCard({
    super.key,
    required this.title,
    required this.caption,
    required this.icon,
    this.selected = false,
    this.badge,
    this.onTap,
  });

  final String title;
  final String caption;

  /// أيقونة القسم المسطحة من `OmranIcons` — مش رسمة أثاث.
  final String icon;
  final bool selected;

  /// The customer's selection order on a room card: ١، ٢، ٣ … Null on a card
  /// that is not picked, and on every section card outside the picker.
  final String? badge;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return SelectableCard(
      selected: selected,
      onTap: onTap,
      padding: const EdgeInsetsDirectional.fromSTEB(8, 10, 8, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          // الأيقونة في النص فوق، ورقم الاختيار في الركن لو الكارت مختار.
          Stack(
            alignment: AlignmentDirectional.center,
            children: [
              AppSectionIcon(icon),
              if (badge != null)
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: _OrderBadge(badge!),
                ),
            ],
          ),
          const SizedBox(height: AppSpace.s7),
          Text(
            title,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.of(context).cardTitle,
          ),
          const SizedBox(height: AppSpace.s2),
          Text(
            caption,
            textAlign: TextAlign.center,
            style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.fieldLabel),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

/// The 2-column section grid. Scrolls with the body; the footer stays fixed
/// underneath, so this grid must never sit in an unbounded Column.
class AppSectionGrid extends StatelessWidget {
  const AppSectionGrid({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    var i = 0;
    while (i < children.length) {
      final hasPair = i + 1 < children.length;
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: children[i]),
              const SizedBox(width: AppSpace.s8),
              Expanded(
                child: hasPair ? children[i + 1] : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      );
      i += hasPair ? 2 : 1;
    }
    return Column(
      children: [
        for (var r = 0; r < rows.length; r++)
          Padding(
            padding: EdgeInsets.only(bottom: r == rows.length - AppSpace.s1 ? 0 : AppSpace.s8),
            child: rows[r],
          ),
      ],
    );
  }
}

/// The number the customer picked a room in. Walnut disc, cream digit.
class _OrderBadge extends StatelessWidget {
  const _OrderBadge(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 22,
      height: 22,
      decoration: const BoxDecoration(
        color: AppColors.primary,
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Text(
          text,
          style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.onAccent),
        ),
      ),
    );
  }
}
