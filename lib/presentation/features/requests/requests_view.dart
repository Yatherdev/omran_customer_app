import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import '../../../widgets/omran_surfaces.dart';
import '../../../widgets/omran_kit.dart';
import '../../../l10n/app_localizations.dart';

/// صف طلب في القايمة: القسم ١٦/٧٠٠، «طلب … · التاريخ» ١٠/٤٠٠، شريحة الحالة
/// جنب الاسم، وسهم في الطرف.
class OmranRequestRow extends StatelessWidget {
  const OmranRequestRow({
    super.key,
    required this.title,
    required this.orderLine,
    required this.status,
    required this.tone,
    this.onTap,
  });

  final String title;
  final String orderLine;
  final String status;
  final OmranPillTone tone;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: Container(
        padding: const EdgeInsets.all(AppSpace.s12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(color: AppColors.hairline),
          boxShadow: AppShadow.card,
        ),
        child: Row(
          children: [
            Container(
              width: AppSize.iconButton,
              height: AppSize.iconButton,
              decoration: BoxDecoration(
                color: AppColors.accentSoft,
                borderRadius: BorderRadius.circular(AppRadius.tile),
                border: Border.all(color: AppColors.iconSquareBorder),
              ),
              child: const Icon(Icons.assignment_outlined,
                  size: AppIconSize.md, color: AppColors.primary),
            ),
            const SizedBox(width: AppSpace.s10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppText.of(context).sectionTitle.copyWith(color: AppColors.heading)),
                  const SizedBox(height: AppSpace.s1),
                  // سطر واحد دايمًا: لو ضاق المكان بيصغر بدل ما يلتف أو يتقطع.
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerEnd,
                    child: Text(
                      orderLine,
                      maxLines: 1,
                      softWrap: false,
                      style: AppText.of(context).caption.copyWith(color: AppColors.muted),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpace.s8),
            // الأيقونة على اليمين بتقول «افتح» — مفيش داعي لسهم كمان.
            OmranStatusPill(label: status, tone: tone),
          ],
        ),
      ),
    );
  }
}

/// «طلباتي»: تابات + قايمة. الشاشة بتبعت العناصر جاهزة.
class RequestsView extends StatelessWidget {
  const RequestsView({
    super.key,
    required this.tabIndex,
    required this.onTab,
    required this.children,
    required this.emptyTitle,
    required this.emptyBody,
    this.emptyAction,
    this.onEmptyAction,
    this.loading = false,
  });

  final int tabIndex;
  final ValueChanged<int> onTab;
  final List<Widget> children;
  final String emptyTitle;
  final String emptyBody;
  final String? emptyAction;
  final VoidCallback? onEmptyAction;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpace.screenPadding,
        AppSpace.s8,
        AppSpace.screenPadding,
        AppSpace.s24,
      ),
      children: [
        Text(l10n.myRequests, style: AppText.of(context).pageTitle.copyWith(color: AppColors.heading)),
        const SizedBox(height: AppSpace.s12),
        OmranTabStrip(labels: <String>[l10n.activeTab, l10n.draftsTab, l10n.finishedTab], index: tabIndex, onChanged: onTab),
        const SizedBox(height: AppSpace.s12),
        if (loading)
          const Padding(
            padding: EdgeInsets.only(top: AppSpace.s32),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (children.isEmpty)
          _Empty(
            title: emptyTitle,
            body: emptyBody,
            action: emptyAction,
            onAction: onEmptyAction,
          )
        else
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const SizedBox(height: AppSpace.s10),
            children[i],
          ],
      ],
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.title, required this.body, this.action, this.onAction});

  final String title;
  final String body;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.s40),
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppColors.cardTop,
              borderRadius: BorderRadius.circular(AppRadius.stat),
              border: Border.all(color: AppColors.iconSquareBorder),
            ),
            child: const Icon(Icons.assignment_outlined,
                size: AppIconSize.xxl, color: AppColors.brass),
          ),
          const SizedBox(height: AppSpace.s12),
          Text(title,
              textAlign: TextAlign.center, style: AppText.of(context).sectionTitle.copyWith(color: AppColors.heading)),
          const SizedBox(height: AppSpace.s6),
          Text(body,
              textAlign: TextAlign.center,
              style: AppText.of(context)
                  .body.copyWith(color: AppColors.body)
                  .copyWith(color: AppColors.muted)),
          if (action != null) ...[
            const SizedBox(height: AppSpace.s16),
            SizedBox(
              height: AppSize.button,
              child: FilledButton(
                onPressed: onAction,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.onAccent,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.button)),
                  padding:
                      const EdgeInsets.symmetric(horizontal: AppSpace.s24),
                ),
                child: Text(action!,
                    style: AppText.of(context)
                        .button
                        .copyWith(color: AppColors.onAccent)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
