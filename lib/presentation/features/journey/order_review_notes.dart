part of 'order_review_screen.dart';

class _ReviewerCard extends StatelessWidget {
  const _ReviewerCard({required this.review});
  final Map<String, dynamic> review;

  @override
  Widget build(BuildContext context) {
    final rawName = (review['reviewer_name'] as String? ?? '').trim();
    final name = rawName.isEmpty
        ? AppLocalizations.of(context).omranTeam
        : rawName;
    final f = AppFormats.of(AppLocalizations.of(context).localeName);
    final date = f.date(review['reviewed_at'] as String?);
    final time = f.time(review['reviewed_at'] as String?);
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s13, vertical: AppSpace.s10),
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
          const SizedBox(width: AppSpace.s10),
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
                  AppLocalizations.of(context).expertReviewedYourRequest,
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
                  AppLocalizations.of(context).generalRequestNotes,
                  style: AppText.of(
                    context,
                  ).sectionTitle.copyWith(color: AppColors.heading),
                ),
              ),
              JourneyChip(label: AppLocalizations.of(context).wholeRequest),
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
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s7),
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

String _notesCountLabel(AppLocalizations l10n, int n) => switch (n) {
  1 => l10n.oneNote,
  2 => l10n.twoNotes,
  _ => l10n.notesCount('$n'),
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
    final name = rawName.isEmpty
        ? AppLocalizations.of(context).roomGenericLabel
        : rawName;
    final lineName = rawName.isEmpty
        ? AppLocalizations.of(context).thisRoom
        : rawName;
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
              const SizedBox(width: AppSpace.s8),
              Expanded(
                child: Text(
                  name,
                  style: AppText.of(
                    context,
                  ).sectionTitle.copyWith(color: AppColors.heading),
                ),
              ),
              if (notes.isNotEmpty)
                JourneyChip(
                  label: _notesCountLabel(
                    AppLocalizations.of(context),
                    notes.length,
                  ),
                ),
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
                const SizedBox(width: AppSpace.s8),
                Expanded(
                  child: Text(
                    AppLocalizations.of(context).expertReviewedLine(lineName),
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
              AppLocalizations.of(context).noRoomPhotos,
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
    final failure = await ref
        .read(orderReviewFlowProvider(widget.requestId).notifier)
        .saveNoteReply(_noteId, body);
    if (!mounted) return;
    setState(() {
      _saving = false;
      if (failure == null) _editing = false;
    });
    if (failure != null) showOmranToast(context, failure.message);
  }

  @override
  Widget build(BuildContext context) {
    final body = widget.note['body'] as String? ?? '';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s7),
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
                          _hasReply
                              ? AppLocalizations.of(context).editAction
                              : AppLocalizations.of(context).replyAction,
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
            const SizedBox(height: AppSpace.s8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: AppTextField(
                    controller: _controller,
                    hint: AppLocalizations.of(context).writeYourReplyToNote,
                    maxLines: 3,
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: AppSpace.s8),
                AppButton(
                  label: AppLocalizations.of(context).reviewSaveNote,
                  expand: false,
                  loading: _saving,
                  onPressed: _controller.text.trim().isEmpty ? null : _save,
                ),
              ],
            ),
          ] else if (_hasReply) ...[
            const SizedBox(height: AppSpace.s8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s10, vertical: AppSpace.s8),
              decoration: BoxDecoration(
                color: AppColors.inputFill,
                borderRadius: BorderRadius.circular(AppRadius.banner),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppLocalizations.of(context).reviewSavedReply,
                    style: AppText.of(context).caption
                        .copyWith(color: AppColors.muted)
                        .copyWith(color: AppColors.labelSection),
                  ),
                  const SizedBox(height: AppSpace.s2),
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
