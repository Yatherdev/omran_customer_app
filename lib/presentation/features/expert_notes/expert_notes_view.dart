import 'package:flutter/material.dart';

import '../../../core/pin_math.dart';
import '../../../core/theme/theme.dart';
import '../../../widgets/app_image.dart';
import '../../../widgets/app_photo_viewer.dart';

/// ملاحظة خبير واحدة.
class OmranExpertNote {
  const OmranExpertNote({
    required this.id,
    required this.title,
    required this.meta,
    required this.body,
    this.reply,
  });

  final String id;

  /// عنوان الحائط أو العنصر، مثل «الحائط الشمال».
  final String title;

  /// «أوضة ١ · صورة ٢».
  final String meta;
  final String body;
  final String? reply;

  bool get hasReply => (reply ?? '').trim().isNotEmpty;
}

/// دبوس على الصورة: رقم الملاحظة وموضعها نسبة من مقاس الصورة (٠ لـ ١).
class OmranNotePin {
  const OmranNotePin({
    required this.number,
    required this.dx,
    required this.dy,
  });

  final int number;
  final double dx;
  final double dy;
}

/// ملاحظات صورة واحدة. كل صورة في الطلب ليها مجموعتها.
class OmranPhotoNotes {
  const OmranPhotoNotes({
    required this.index,
    required this.imageUrl,
    required this.notes,
    this.label = 'صورة',
    this.emptyLabel = 'مفيش ملاحظات',
    this.pins = const <OmranNotePin>[],
    this.selectedNote,
  });

  /// ترتيب الصورة في الطلب (١، ٢، ٣…).
  final int index;
  final String imageUrl;
  final List<OmranExpertNote> notes;

  /// «صورة» — بيتكتب قبل الرقم.
  final String label;
  final String emptyLabel;

  /// مواضع الملاحظات على الصورة. فاضية = الصورة من غير دبابيس.
  final List<OmranNotePin> pins;

  /// رقم الملاحظة المختارة (index من ٠) — دبوسها بيبان مميّز.
  final int? selectedNote;

  bool get isEmpty => notes.isEmpty;
}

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
class _PhotoGroup extends StatelessWidget {
  const _PhotoGroup({
    required this.group,
    required this.onReply,
    this.onSelect,
  });

  final OmranPhotoNotes group;
  final ValueChanged<OmranExpertNote> onReply;
  final ValueChanged<int>? onSelect;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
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
          _PinnedPhoto(group: group),
          const SizedBox(height: AppSpace.s10),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${group.label} ${_ar(group.index)}',
                  style: text.caption.copyWith(color: AppColors.muted).copyWith(
                    color: AppColors.heading),
                ),
              ),
              Text(
                group.isEmpty
                    ? group.emptyLabel
                    : '${_ar(group.notes.length)} ملاحظات',
                style: text.caption.copyWith(color: AppColors.muted).copyWith(
                  color: group.isEmpty ? AppColors.faint : null,
                ),
              ),
            ],
          ),
          if (!group.isEmpty) ...[
            for (var i = 0; i < group.notes.length; i++) ...[
              const SizedBox(height: AppSpace.s10),
              Container(height: AppBorder.hairline, color: AppColors.hairline),
              const SizedBox(height: AppSpace.s10),
              _NoteBody(
                number: i + 1,
                note: group.notes[i],
                onReply: () => onReply(group.notes[i]),
                onSelect: onSelect == null ? null : () => onSelect!(i),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

/// الصورة نفسها بحجم مقروء وعليها دبابيس مرقّمة.
class _PinnedPhoto extends StatelessWidget {
  const _PinnedPhoto({required this.group});

  final OmranPhotoNotes group;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => openPhotoViewer(context, urls: <String>[group.imageUrl]),
      child: ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.row),
      child: AspectRatio(
        aspectRatio: 4 / 3,
        child: LayoutBuilder(
          builder: (context, box) => Stack(
            fit: StackFit.expand,
            children: [
              AppImage(url: group.imageUrl),
              for (final pin in group.pins)
                // من الشمال مباشرة: PositionedDirectional بتبدّل start مع
                // اتجاه النص، فالدبوس كان بيطلع في المكان المعكوس في RTL.
                Positioned(
                  top: pinTop(
                    pin.dy,
                    box.maxHeight,
                    28,
                    minFraction: 0.03,
                    maxFraction: 0.92,
                  ),
                  left: pinLeft(
                    pin.dx,
                    box.maxWidth,
                    28,
                    minFraction: 0.03,
                    maxFraction: 0.94,
                  ),
                  child: _PinDot(
                    number: pin.number,
                    selected: group.selectedNote != null &&
                        pin.number == group.selectedNote! + 1,
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
    );
  }
}

/// دبوس رقم على الصورة. المختار أكبر وبلون النحاس.
class _PinDot extends StatelessWidget {
  const _PinDot({required this.number, this.selected = false});

  final int number;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final size = selected ? 28.0 : 22.0;
    // حلقة فاتحة حوالين الدبوس عشان يبان على الصور الغامقة والفاتحة،
    // وجواها الدبوس نفسه: غامق، أو نحاسي لو مختار.
    return Container(
      width: size + 6,
      height: size + 6,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.onAccent,
        shape: BoxShape.circle,
        boxShadow: AppShadow.card,
      ),
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.brass : AppColors.primary,
          shape: BoxShape.circle,
        ),
        child: Text(
          _ar(number),
          style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(
                color: AppColors.onAccent),
        ),
      ),
    );
  }
}

/// جسم الملاحظة: رقم، عنوان، نص، والرد لو موجود، وزرار واحد.
class _NoteBody extends StatelessWidget {
  const _NoteBody({
    required this.number,
    required this.note,
    required this.onReply,
    this.onSelect,
  });

  final int number;
  final OmranExpertNote note;
  final VoidCallback onReply;
  final VoidCallback? onSelect;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onSelect,
          child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _NumberBadge(number: number),
            const SizedBox(width: AppSpace.s8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(note.title,
                      style: text.caption.copyWith(color: AppColors.muted).copyWith(
                        color: AppColors.heading)),
                  const SizedBox(height: 1),
                  Text(note.meta, style: text.caption.copyWith(color: AppColors.muted)),
                ],
              ),
            ),
          ],
          ),
        ),
        const SizedBox(height: AppSpace.s6),
        Text(note.body, style: text.body.copyWith(color: AppColors.body)),
        if (note.hasReply) ...[
          const SizedBox(height: AppSpace.s8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.s11, vertical: AppSpace.s8),
            decoration: BoxDecoration(
              color: AppColors.accentSoft,
              borderRadius: BorderRadius.circular(AppRadius.row),
              border: Border.all(color: AppColors.hairline),
            ),
            child: Text('ردك: ${note.reply}', style: text.caption.copyWith(color: AppColors.muted)),
          ),
        ],
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton(
            onPressed: onReply,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.s8, vertical: AppSpace.s4),
              minimumSize: const Size(0, AppSize.iconButton),
              foregroundColor: AppColors.primary,
            ),
            child: Text(
              note.hasReply ? 'تعديل الرد' : 'رد',
              style: text.caption.copyWith(color: AppColors.muted),
            ),
          ),
        ),
      ],
    );
  }
}

class _NumberBadge extends StatelessWidget {
  const _NumberBadge({required this.number});

  final int number;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 20,
      height: 20,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: AppColors.primary,
        shape: BoxShape.circle,
      ),
      child: Text(
        _ar(number),
        style: AppText.of(context)
            .caption.copyWith(color: AppColors.muted)
            .copyWith(color: AppColors.onAccent),
      ),
    );
  }
}

/// أرقام عربية-هندية زي باقي التطبيق.
String _ar(int n) => '$n'.replaceAllMapped(
      RegExp(r'[0-9]'),
      (m) => const ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'][
          int.parse(m.group(0)!)],
    );
