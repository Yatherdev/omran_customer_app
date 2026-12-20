import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import '../../../widgets/app_image.dart';

/// ملاحظة خبير واحدة.
class OmranExpertNote {
  const OmranExpertNote({
    required this.id,
    required this.title,
    required this.meta,
    required this.body,
    this.thumbUrl,
    this.reply,
  });

  final String id;

  /// عنوان الحائط أو العنصر، مثل «الحائط الشمال».
  final String title;

  /// «أوضة ١ · صورة ٢».
  final String meta;
  final String body;
  final String? thumbUrl;
  final String? reply;

  bool get hasReply => (reply ?? '').trim().isNotEmpty;
}

/// «ملاحظات الخبير» على السلم.
///
/// قاعدة واحدة لكل ملاحظة: صندوق الرد بيظهر لما يكون فيه رد، والزرار
/// واحد بس — «رد» قبل الرد و«تعديل الرد» بعده. مفيش حالتين مختلفتين.
class ExpertNotesView extends StatelessWidget {
  const ExpertNotesView({
    super.key,
    required this.notes,
    required this.onReply,
    this.emptyTitle = 'مفيش ملاحظات لسه',
    this.emptyBody = 'لما الخبير يعلّق على صورك هتظهر هنا.',
    this.loading = false,
  });

  final List<OmranExpertNote> notes;
  final ValueChanged<OmranExpertNote> onReply;
  final String emptyTitle;
  final String emptyBody;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Center(child: CircularProgressIndicator());
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.screenPadding,
        AppSpace.s12,
        AppSpace.screenPadding,
        AppSpace.s24,
      ),
      itemCount: notes.isEmpty ? 1 : notes.length,
      separatorBuilder: (_, __) => const SizedBox(height: AppSpace.s12),
      itemBuilder: (context, i) {
        if (notes.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(AppSpace.s16),
            decoration: BoxDecoration(
              color: AppColors.cardTop,
              borderRadius: BorderRadius.circular(AppRadius.card),
              border: Border.all(color: AppColors.dashedBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(emptyTitle, style: AppText.of(context).section),
                const SizedBox(height: AppSpace.s4),
                Text(emptyBody,
                    style: AppText.of(context)
                        .caption
                        .copyWith(color: AppColors.muted)),
              ],
            ),
          );
        }
        final n = notes[i];
        return Container(
          padding: const EdgeInsets.all(AppSpace.s14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: AppColors.hairline),
            boxShadow: AppShadow.card,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (n.thumbUrl != null) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.row),
                      child: SizedBox(
                        width: 44,
                        height: 44,
                        child: AppImage(url: n.thumbUrl!),
                      ),
                    ),
                    const SizedBox(width: AppSpace.s10),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(n.title, style: AppText.of(context).section),
                        const SizedBox(height: AppSpace.s1),
                        Text(n.meta, style: AppText.of(context).tiny),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.s8),
              Text(n.body,
                  style: AppText.of(context).body.copyWith(height: 1.7)),
              if (n.hasReply) ...[
                const SizedBox(height: AppSpace.s8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.s9, vertical: AppSpace.s8),
                  decoration: BoxDecoration(
                    color: AppColors.cardTop,
                    borderRadius: BorderRadius.circular(AppRadius.row),
                    border: Border.all(color: AppColors.iconSquareBorder),
                  ),
                  child: Text.rich(
                    TextSpan(children: [
                      TextSpan(
                        text: 'ردك: ',
                        style: AppText.of(context).caption.copyWith(
                              color: AppColors.labelSection,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      TextSpan(text: n.reply),
                    ]),
                    style: AppText.of(context)
                        .caption
                        .copyWith(color: AppColors.body, height: 1.6),
                  ),
                ),
              ],
              const SizedBox(height: AppSpace.s10),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: SizedBox(
                  height: 38,
                  child: OutlinedButton(
                    onPressed: () => onReply(n),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      backgroundColor:
                          n.hasReply ? AppColors.surface : AppColors.primary,
                      side: BorderSide(
                        color: n.hasReply
                            ? AppColors.inputBorder
                            : AppColors.primary,
                        width: AppBorder.focus,
                      ),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.control)),
                      padding: const EdgeInsets.symmetric(
                          horizontal: AppSpace.s16),
                    ),
                    child: Text(
                      n.hasReply ? 'تعديل الرد' : 'رد',
                      style: AppType.of(context).buttonSecondary.copyWith(
                            color: n.hasReply
                                ? AppColors.primary
                                : AppColors.onPrimary,
                          ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
