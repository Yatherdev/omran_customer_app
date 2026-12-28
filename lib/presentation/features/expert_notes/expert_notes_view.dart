import 'package:flutter/material.dart';

import '../../../core/formatters.dart';
import '../../../core/pin_math.dart';
import '../../../l10n/app_localizations.dart';
import '../../../core/theme/theme.dart';
import '../../../widgets/app_image.dart';
import '../../../widgets/app_photo_viewer.dart';

import 'expert_notes_models.dart';

export 'expert_notes_models.dart';

part 'expert_notes_widgets.dart';

/// «ملاحظات الخبير» على السلم.
///
/// الملاحظات بتتعرض لكل صورة لوحدها: الصورة وتحتها ملاحظاتها المرقّمة،
/// ولو صورة ملهاش ملاحظات بتظهر بخط صغير «مفيش ملاحظات» — عشان العميل
/// يعرف إن الخبير شافها وماكتبش، مش إنها ضاعت.
class ExpertNotesView extends StatelessWidget {
  const ExpertNotesView({
    super.key,
    required this.groups,
    required this.onReply,
    this.loading = false,
    this.emptyTitle = 'مفيش ملاحظات لسه',
    this.emptyBody = 'لما الخبير يعلّق على صورك هتظهر هنا.',
    this.onSelect,
  });

  final List<OmranPhotoNotes> groups;
  final void Function(OmranPhotoNotes group, OmranExpertNote note) onReply;
  final bool loading;
  final String emptyTitle;
  final String emptyBody;

  /// لما العميل يلمس ملاحظة، الشاشة تحدّد دبوسها.
  final void Function(OmranPhotoNotes group, int noteIndex)? onSelect;

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (groups.isEmpty) {
      return ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(
          AppSpace.screenPadding,
          AppSpace.s12,
          AppSpace.screenPadding,
          AppSpace.s24,
        ),
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpace.s16),
            decoration: BoxDecoration(
              color: AppColors.cardTop,
              borderRadius: BorderRadius.circular(AppRadius.card),
              border: Border.all(color: AppColors.dashedBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(emptyTitle, style: AppText.of(context).sectionTitle.copyWith(color: AppColors.heading)),
                const SizedBox(height: AppSpace.s4),
                Text(emptyBody,
                    style: AppText.of(context)
                        .caption.copyWith(color: AppColors.muted)),
              ],
            ),
          ),
        ],
      );
    }
    return ListView.separated(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpace.screenPadding,
        AppSpace.s12,
        AppSpace.screenPadding,
        AppSpace.s24,
      ),
      itemCount: groups.length,
      separatorBuilder: (_, __) => const SizedBox(height: AppSpace.s12),
      itemBuilder: (context, i) => _PhotoGroup(
        group: groups[i],
        onReply: (note) => onReply(groups[i], note),
        onSelect: onSelect == null ? null : (index) => onSelect!(groups[i], index),
      ),
    );
  }
}

/// مجموعة صورة: رأس فيه الصورة ورقمها وعدد الملاحظات، وتحته الملاحظات.
