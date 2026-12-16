import 'package:flutter/material.dart';
import '../core/kit/app_icons.dart';
import '../core/theme/theme.dart';

/// One card in the section grid: 1.5px border, radius 14, white; the chosen one
/// takes a walnut border and #F7F2EB fill. Icon square 30 at the top-start,
/// name 11/700, caption 9/#7A6B5E in the customer's own words.
/// Two columns, 8px gap. Never a Material Card: it brings its own elevation
/// and radius and the grid stops matching.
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
  final String icon;
  final bool selected;

  /// The customer's selection order on a room card: ١، ٢، ٣ … Null on a card
  /// that is not picked, and on every section card outside the picker.
  final String? badge;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.accentSoft : AppColors.paper,
      borderRadius: BorderRadius.circular(AppRadius.noteCard),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.noteCard),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.noteCard),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.inputBorder,
              width: 1.5,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  AppSectionIcon(icon),
                  const Spacer(),
                  if (badge != null) _OrderBadge(badge!),
                ],
              ),
              const SizedBox(height: 6),
              Text(title, style: AppType.of(context).sectionCardTitle),
              const SizedBox(height: 1),
              Text(
                caption,
                style: AppType.of(context).sectionCardCaption,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The 2-column section grid. Scrolls with the body; the footer stays fixed
/// underneath, so this grid must never sit in an unbounded Column.
class AppSectionGrid extends StatelessWidget {
  const AppSectionGrid({super.key, required this.children, this.wideIndexes = const <int>{}});

  final List<Widget> children;

  /// Indexes that take the full width, e.g. «فرش أثاث كامل» which is a room
  /// list rather than one more room type. With seven sections it also keeps the
  /// last row from ending in a lonely half-empty card.
  final Set<int> wideIndexes;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    var i = 0;
    while (i < children.length) {
      if (wideIndexes.contains(i)) {
        rows.add(children[i]);
        i += 1;
        continue;
      }
      final hasPair = i + 1 < children.length && !wideIndexes.contains(i + 1);
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: children[i]),
              const SizedBox(width: 8),
              Expanded(child: hasPair ? children[i + 1] : const SizedBox.shrink()),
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
            padding: EdgeInsets.only(bottom: r == rows.length - 1 ? 0 : 8),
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
          style: AppType.of(context).pill.copyWith(color: AppColors.onAccent),
        ),
      ),
    );
  }
}
