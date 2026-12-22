part of 'order_review_screen.dart';

class _ReviewerCard extends StatelessWidget {
  const _ReviewerCard({required this.review});
  final Map<String, dynamic> review;

  @override
  Widget build(BuildContext context) {
    final rawName = (review['reviewer_name'] as String? ?? '').trim();
    final name = rawName.isEmpty ? 'فريق عمران' : rawName;
    final date = formatDateAr(review['reviewed_at'] as String?);
    final time = formatTimeAr(review['reviewed_at'] as String?);
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: AppColors.primary,
            child: Text(
              name.characters.first,
              style: AppText.of(context).caption
                  .copyWith(color: AppColors.muted)
                  .copyWith(color: AppColors.onAccent),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: AppText.of(context).caption
                      .copyWith(color: AppColors.muted)
                      .copyWith(color: AppColors.heading),
                ),
                Text(
                  'خبير في فريق عمران · راجع طلبك',
                  style: AppText.of(context).caption
                      .copyWith(color: AppColors.muted)
                      .copyWith(color: AppColors.disabledText),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                date,
                style: AppText.of(context).caption
                    .copyWith(color: AppColors.muted)
                    .copyWith(color: AppColors.disabledText),
              ),
              Text(
                time,
                style: AppText.of(context).caption
                    .copyWith(color: AppColors.muted)
                    .copyWith(color: AppColors.disabledText),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GeneralNotesCard extends StatelessWidget {
  const _GeneralNotesCard({required this.notes});
  final List<Map<String, dynamic>> notes;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'ملاحظات عامة على الطلب',
                  style: AppText.of(
                    context,
                  ).sectionTitle.copyWith(color: AppColors.heading),
                ),
              ),
              const JourneyChip(label: 'على الطلب كله'),
            ],
          ),
          const SizedBox(height: AppSpace.x2),
          for (var i = 0; i < notes.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: AppColors.rowLine),
            _NoteLine(text: notes[i]['body'] as String? ?? ''),
          ],
        ],
      ),
    );
  }
}

class _NoteLine extends StatelessWidget {
  const _NoteLine({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Text(
        text,
        style: AppText.of(context).caption
            .copyWith(color: AppColors.muted)
            .copyWith(color: AppColors.muted),
      ),
    );
  }
}

IconData _roomIcon(String name) {
  if (name.contains('مطبخ')) return Icons.kitchen_outlined;
  if (name.contains('نوم') || name.contains('غرفة')) {
    return Icons.bed_outlined;
  }
  if (name.contains('تليفزيون') || name.contains('تلفزيون')) {
    return Icons.tv_outlined;
  }
  if (name.contains('سفرة') || name.contains('دريسنج')) {
    return Icons.table_restaurant_outlined;
  }
  return Icons.chair_outlined;
}

String _notesCountLabel(int n) => switch (n) {
  1 => 'ملاحظة واحدة',
  2 => 'ملاحظتين',
  _ => '${formatCountAr(n)} ملاحظات',
};

class _RoomBlock extends StatelessWidget {
  const _RoomBlock({
    required this.room,
    required this.requestId,
    required this.compact,
  });
  final Map<String, dynamic> room;
  final String requestId;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final rawName = (room['name'] as String? ?? '').trim();
    final name = rawName.isEmpty ? 'أوضة' : rawName;
    final lineName = rawName.isEmpty ? 'الأوضة دي' : rawName;
    final notes = ((room['notes'] as List?) ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    final photos = ((room['photos'] as List?) ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    final innerGap = compact ? 8.0 : 10.0;

    return AppCard(
      padding: const EdgeInsetsDirectional.fromSTEB(13, 12, 13, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // room header: icon + name right, notes-count chip left
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: AppColors.inputFill,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  _roomIcon(name),
                  size: 17,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  name,
                  style: AppText.of(
                    context,
                  ).sectionTitle.copyWith(color: AppColors.heading),
                ),
              ),
              if (notes.isNotEmpty)
                JourneyChip(label: _notesCountLabel(notes.length)),
            ],
          ),
          SizedBox(height: innerGap),
          if (notes.isEmpty)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 20,
                  height: 20,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.oakHighlight,
                  ),
                  child: const Icon(Icons.check, size: 13, color: Colors.white),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'الخبير راجع $lineName ومفيش عليها ملاحظات. مفيش تعديل مطلوب، والطلب زي ما هو.',
                    style: AppText.of(context).caption
                        .copyWith(color: AppColors.muted)
                        .copyWith(color: AppColors.muted),
                  ),
                ),
              ],
            )
          else
            for (var i = 0; i < notes.length; i++) ...[
              if (i > 0) const Divider(height: 1, color: AppColors.rowLine),
              _RoomNote(note: notes[i], requestId: requestId),
            ],
          if (photos.isNotEmpty) ...[
            SizedBox(height: innerGap),
            _RoomPhotos(photos: photos),
          ] else ...[
            SizedBox(height: innerGap),
            Text(
              'مفيش صور مرفوعة للأوضة دي.',
              style: AppText.of(context).caption
                  .copyWith(color: AppColors.muted)
                  .copyWith(color: AppColors.disabledText),
            ),
          ],
        ],
      ),
    );
  }
}

class _RoomNote extends ConsumerStatefulWidget {
  const _RoomNote({required this.note, required this.requestId});
  final Map<String, dynamic> note;
  final String requestId;

  @override
  ConsumerState<_RoomNote> createState() => _RoomNoteState();
}

class _RoomNoteState extends ConsumerState<_RoomNote> {
  bool _editing = false;
  bool _saving = false;
  late final TextEditingController _controller;

  String get _noteId => widget.note['id'] as String? ?? '';
  Map<String, dynamic>? get _reply =>
      widget.note['reply'] as Map<String, dynamic>?;
  bool get _hasReply => _reply != null;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: _reply?['body'] as String? ?? '');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final body = _controller.text.trim();
    if (body.isEmpty || _saving) return;
    setState(() => _saving = true);
    try {
      await ref.read(journeyRepositoryProvider).saveNoteReply(_noteId, body);
      ref.invalidate(_reviewProvider(widget.requestId));
      if (mounted) setState(() => _editing = false);
    } catch (e) {
      logError('order_review_screen._RoomNote._save', e);
      if (mounted) {
        showOmranToast(
          context,
          failureFrom(e, operation: 'save_note_reply').message,
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final body = widget.note['body'] as String? ?? '';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: body,
                  style: AppText.of(context).caption
                      .copyWith(color: AppColors.muted)
                      .copyWith(color: AppColors.muted),
                ),
                if (!_editing)
                  WidgetSpan(
                    alignment: PlaceholderAlignment.baseline,
                    baseline: TextBaseline.alphabetic,
                    child: GestureDetector(
                      onTap: () => setState(() {
                        _editing = true;
                        _controller.text = _reply?['body'] as String? ?? '';
                      }),
                      child: Padding(
                        padding: const EdgeInsetsDirectional.only(start: 6),
                        child: Text(
                          _hasReply ? 'تعديل' : 'رد',
                          style: AppText.of(context).caption
                              .copyWith(color: AppColors.muted)
                              .copyWith(color: AppColors.muted),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (_editing) ...[
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: AppTextField(
                    controller: _controller,
                    hint: 'اكتب ردك على الملاحظة دي',
                    maxLines: 3,
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 8),
                AppButton(
                  label: 'احفظ الملاحظة',
                  expand: false,
                  loading: _saving,
                  onPressed: _controller.text.trim().isEmpty ? null : _save,
                ),
              ],
            ),
          ] else if (_hasReply) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.inputFill,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'ردك المحفوظ',
                    style: AppText.of(context).caption
                        .copyWith(color: AppColors.muted)
                        .copyWith(color: AppColors.labelSection),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _reply!['body'] as String? ?? '',
                    style: AppText.of(context).caption
                        .copyWith(color: AppColors.muted)
                        .copyWith(color: AppColors.body),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
