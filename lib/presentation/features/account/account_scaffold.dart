import 'package:flutter/material.dart';
import '../../../widgets/app_icons.dart';
import '../../../core/theme/theme.dart';
import '../../../widgets/omran_back_button.dart';


/// Hairline divider color for account pages.
const Color kAccountHairline = AppColors.hairline;

/// Shared scaffold for every حسابي sub-page: RTL back chevron at the
/// top right, title next to it, scrollable body, optional pinned bottom.
class AccountScaffold extends StatelessWidget {
  const AccountScaffold({
    super.key,
    required this.title,
    required this.child,
    this.bottom,
  });

  final String title;
  final Widget child;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.screenPadding,
                vertical: AppSpace.x3,
              ),
              child: Row(
                children: [
                  // RTL: back chevron sits at the right edge, pointing right.
                  const OmranBackButton(),
                  Expanded(child: Text(title, style: AppText.of(context).pageTitle.copyWith(color: AppColors.heading))),
                ],
              ),
            ),
            const Divider(height: 1, color: kAccountHairline),
            Expanded(child: child),
            if (bottom != null) bottom!,
          ],
        ),
      ),
    );
  }
}

/// White rounded card used across the account pages: hairline border plus
/// the warm soft shadow from the design tokens.
class AccountCard extends StatelessWidget {
  const AccountCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpace.x4),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppRadius.chip),
        border: Border.all(color: AppColors.hairline),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Gold section label above a card group, with an optional leading icon.
class AccountSectionLabel extends StatelessWidget {
  const AccountSectionLabel(this.text, {super.key, this.icon});

  final String text;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(
        start: AppSpace.x1,
        bottom: AppSpace.x2,
      ),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 15, color: AppColors.accentGold),
            const SizedBox(width: AppSpace.x1),
          ],
          Text(
            text,
            style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(
              color: AppColors.accentGold),
          ),
        ],
      ),
    );
  }
}

/// One row inside an AccountCard group: icon tile + label + chevron.
/// [value] is the quiet answer on the left (٢ عنوان، عربي، سارية).
class AccountRow extends StatelessWidget {
  const AccountRow({
    super.key,
    required this.icon,
    required this.label,
    this.onTap,
    this.trailing,
    this.value,
    this.destructive = false,
    this.iconPaths,
  });

  final IconData icon;
  final String? iconPaths;
  final String label;
  final VoidCallback? onTap;
  final Widget? trailing;
  final String? value;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    // الصف اللي مش بيعمل حاجة: النص بيبقى باهت (والسهم بيفضل مكانه).
    final active = onTap != null;
    final color = !active
        ? AppColors.muted
        : destructive
            ? AppColors.clay700
            : AppColors.textBrown;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.x4,
          vertical: AppSpace.x2 + AppSpace.s2,
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: destructive
                    ? AppColors.clay100
                    : AppColors.oak100,
                borderRadius: BorderRadius.circular(AppRadius.banner),
              ),
              child: iconPaths == null
                  ? Icon(icon, size: 21, color: color)
                  : AppIcon(iconPaths!, size: 21, color: color),
            ),
            const SizedBox(width: AppSpace.x3),
            Expanded(
              child: Text(
                label,
                style: AppText.of(context).body.copyWith(color: AppColors.body).copyWith(color: color),
              ),
            ),
            if (value != null) ...[
              Text(
                value!,
                style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.muted),
              ),
              const SizedBox(width: AppSpace.x2),
            ],
            if (trailing != null) trailing!,
            if (trailing == null)
              const Icon(Icons.chevron_right, color: AppColors.oak400),
          ],
        ),
      ),
    );
  }
}

/// Hairline-separated column of AccountRows inside an AccountCard.
class AccountGroup extends StatelessWidget {
  const AccountGroup({super.key, required this.rows});

  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    return AccountCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: kAccountHairline),
            rows[i],
          ],
        ],
      ),
    );
  }
}

/// Approved empty-state block used on ضماناتي / العناوين / الشكاوى.
class AccountEmptyState extends StatelessWidget {
  const AccountEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.footer,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final String? footer;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.x6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                color: AppColors.oak100,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 32, color: AppColors.oak600),
            ),
            const SizedBox(height: AppSpace.x4),
            Text(title, style: AppText.of(context).sectionTitle.copyWith(color: AppColors.heading)),
            const SizedBox(height: AppSpace.x2),
            Text(
              message,
              style: AppText.of(context).caption.copyWith(color: AppColors.muted),
              textAlign: TextAlign.center,
            ),
            if (actionLabel != null) ...[
              const SizedBox(height: AppSpace.x4),
              FilledButton(
                onPressed: onAction,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.textBrown,
                ),
                child: Text(actionLabel!),
              ),
            ],
            if (footer != null) ...[
              const SizedBox(height: AppSpace.x4),
              Text(footer!, style: AppText.of(context).caption.copyWith(color: AppColors.muted), textAlign: TextAlign.center),
            ],
          ],
        ),
      ),
    );
  }
}
