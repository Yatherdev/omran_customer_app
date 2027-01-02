import 'package:flutter/material.dart';
import '../../../core/count_forms.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/formatters.dart';
import '../../../widgets/app_icons.dart';
import '../../../core/theme/theme.dart';
import '../../../data/warranty_repository.dart';
import '../../../widgets/app_loading_bar.dart';
import '../../../widgets/app_refresh.dart';
import '../../../widgets/app_feedback.dart';
import '../../../widgets/glass_kit.dart';
import '../../../../l10n/app_localizations.dart';
import '../new_request/room_localization.dart';
import '../../../core/app_failure.dart';

/// ضماناتي: كارت واحد، صف لكل ضمان، الحالة باللون.
class WarrantiesScreen extends ConsumerWidget {
  const WarrantiesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(myWarrantiesProvider);
    return GlassScaffold(
      title: l10n.warrantiesTitle,
      child: async.when(
        loading: () => const AppLoadingBar(),
        error: (e, __) => AppErrorState(
          failure: failureFrom(e, operation: 'load_warranties'),
          title: l10n.warrantiesLoadError,
          onRetry: () => ref.invalidate(myWarrantiesProvider),
        ),
        data: (items) => items.isEmpty
            ? AppEmptyState(
                title: l10n.noWarranties,
                message: l10n.noWarrantiesMessage,
                iconPaths: OmranIcons.check,
              )
            : AppRefresh(
                onRefresh: () => refreshAll(ref, [myWarrantiesProvider]),
                child: _WarrantyList(items: items),
              ),
      ),
    );
  }
}

class _WarrantyList extends StatelessWidget {
  const _WarrantyList({required this.items});

  final List<SectionWarranty> items;

  @override
  Widget build(BuildContext context) {
    final s = Sizes.of(context);
    final active = items.where((w) => w.isActive).length;
    return ListView(
      padding: EdgeInsetsDirectional.fromSTEB(
        s.d(AppSpace.glassPadH),
        s.d(10),
        s.d(AppSpace.glassPadH),
        s.d(40),
      ),
      children: [
        Padding(
          padding: EdgeInsetsDirectional.symmetric(horizontal: s.d(6)),
          child: Text(
            AppLocalizations.of(context).countWarranties(
              items.length,
              active,
              AppFormats.of(AppLocalizations.of(context).localeName),
            ),
            style: AppText.of(context).caption
                .copyWith(color: AppColors.muted)
                .copyWith(color: AppColors.glassLabel),
          ),
        ),
        SizedBox(height: s.d(AppSpace.glassGapSmall)),
        GlassCard(
          radius: AppRadius.glassWarranty,
          fill: AppColors.glassCardSoft,
          shadows: AppShadow.glassWarranty,
          padding: EdgeInsetsDirectional.symmetric(
            horizontal: s.d(AppSpace.glassPadH),
            vertical: s.d(2),
          ),
          child: Column(
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0)
                  Divider(height: 1, thickness: 1, color: AppColors.glassLine),
                _WarrantyRow(item: items[i]),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _WarrantyRow extends StatelessWidget {
  const _WarrantyRow({required this.item});

  final SectionWarranty item;

  @override
  Widget build(BuildContext context) {
    final s = Sizes.of(context);
    final text = AppText.of(context);
    final tone = item.isActive ? AppColors.success : AppColors.error;
    final days = item.isActive ? item.daysLeft.clamp(0, 100000) : 0;
    return InkWell(
      onTap: () => context.push(
        '/account/complaint?kind=صيانة&request=${item.requestId}',
      ),
      child: Padding(
        padding: EdgeInsetsDirectional.symmetric(
          vertical: s.d(AppSpace.glassRowPadVTight),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: s.d(7),
                  height: s.d(7),
                  decoration: BoxDecoration(
                    color: tone,
                    shape: BoxShape.circle,
                  ),
                ),
                SizedBox(width: s.d(8)),
                Text(
                  localizedRoomNameFromArabic(
                    AppLocalizations.of(context),
                    item.titleAr,
                    isArabic: AppLocalizations.of(context).localeName != 'en',
                  ),
                  style: text.cardTitle.copyWith(color: AppColors.glassInk),
                ),
                const Spacer(),
                Text(
                  AppLocalizations.of(context).warrantyDaysLeft(
                    AppFormats.of(
                      AppLocalizations.of(context).localeName,
                    ).digits(days),
                  ),
                  style: text.cardTitle
                      .copyWith(color: AppColors.glassInk)
                      .copyWith(color: tone),
                ),
              ],
            ),
            SizedBox(height: s.d(10)),
            Row(
              children: [
                Text(
                  item.orderNumber,
                  style: text.caption.copyWith(color: AppColors.glassMeta),
                ),
                SizedBox(width: s.d(12)),
                Expanded(
                  child: ThinBar(
                    value: _remainingShare(item),
                    color: tone,
                    height: AppSize.glassBarThin,
                    track: AppColors.glassTrackSoft,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// نسبة المدة الفاضلة من إجمالي مدة الضمان.
  double _remainingShare(SectionWarranty item) {
    final start = DateTime.tryParse(item.startsOn);
    final end = DateTime.tryParse(item.endsOn);
    if (start == null || end == null) return item.isActive ? 1 : 0;
    final total = end.difference(start).inDays;
    if (total <= 0) return item.isActive ? 1 : 0;
    return (item.daysLeft / total).clamp(0.0, 1.0);
  }
}
