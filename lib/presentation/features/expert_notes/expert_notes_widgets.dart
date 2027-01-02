part of 'expert_notes_view.dart';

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
                  '${group.label} ${_ar(context, group.index)}',
                  style: text.caption.copyWith(color: AppColors.muted).copyWith(
                    color: AppColors.heading),
                ),
              ),
              Text(
                group.isEmpty
                    ? uiCopy(AppLocalizations.of(context),
                        ar: group.emptyLabel, en: 'No notes yet')
                    : group.notes.length == 1
                        ? AppLocalizations.of(context).expertNotesCountOne
                        : AppLocalizations.of(context).expertNotesCount(
                            _ar(context, group.notes.length)),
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
          _ar(context, number),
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
                  const SizedBox(height: AppSpace.s1),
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
            child: Text(
                AppLocalizations.of(context).expertYourReply(note.reply ?? ''),
                style: text.caption.copyWith(color: AppColors.muted)),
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
              note.hasReply
                  ? AppLocalizations.of(context).expertEditReply
                  : AppLocalizations.of(context).expertReply,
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
        _ar(context, number),
        style: AppText.of(context)
            .caption.copyWith(color: AppColors.muted)
            .copyWith(color: AppColors.onAccent),
      ),
    );
  }
}

/// أرقام بلغة الواجهة — عربية-هندية في العربي ولاتينية في الإنجليزي.
String _ar(BuildContext context, int n) =>
    AppFormats.of(AppLocalizations.of(context).localeName).digits(n);
