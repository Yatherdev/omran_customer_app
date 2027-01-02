part of 'order_review_screen.dart';

class _RoomPhotos extends ConsumerStatefulWidget {
  const _RoomPhotos({required this.photos});
  final List<Map<String, dynamic>> photos;

  @override
  ConsumerState<_RoomPhotos> createState() => _RoomPhotosState();
}

class _RoomPhotosState extends ConsumerState<_RoomPhotos> {
  final _controller = PageController();
  int _index = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _go(int i) {
    if (i < 0 || i >= widget.photos.length) return;
    _controller.animateToPage(
      i,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final photos = widget.photos;
    if (photos.isEmpty) return const SizedBox.shrink();
    final paths = [for (final p in photos) p['storage_path'] as String? ?? ''];
    final urls =
        ref.watch(requestMediaUrlsProvider(paths.join('\n'))).valueOrNull ??
        const <String, String>{};
    final single = photos.length == 1;
    final totalAnnotations = photos.fold<int>(
      0,
      (a, p) => a + ((p['annotations'] as List?) ?? const []).length,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AspectRatio(
          aspectRatio: 3 / 2,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.control),
            child: Stack(
              children: [
                PageView.builder(
                  controller: _controller,
                  itemCount: photos.length,
                  onPageChanged: (i) => setState(() => _index = i),
                  itemBuilder: (ctx, i) {
                    final photo = photos[i];
                    final path = photo['storage_path'] as String? ?? '';
                    final annotations =
                        ((photo['annotations'] as List?) ?? const [])
                            .whereType<Map<String, dynamic>>()
                            .toList();
                    return GestureDetector(
                      onTap: () => openPhotoViewer(
                        context,
                        urls: <String>[
                          for (final p in photos) urls[p['storage_path']] ?? '',
                        ],
                        initial: i,
                      ),
                      child: LayoutBuilder(
                        builder: (ctx, c) => Stack(
                          fit: StackFit.expand,
                          children: [
                            urls[path] != null
                                ? AppImage(url: urls[path]!, fit: BoxFit.cover)
                                : Container(color: AppColors.oak200),
                            for (var k = 0; k < annotations.length; k++) ...[
                              Builder(
                                builder: (_) {
                                  final px = asNum(annotations[k]['x'])
                                      ?.toDouble();
                                  final py = asNum(annotations[k]['y'])
                                      ?.toDouble();
                                  if (px == null || py == null) {
                                    return const SizedBox.shrink();
                                  }
                                  // نفس حساب شاشة ملاحظات الخبير: pin_math
                                  // بتظبط النسبة الغلط على حد الصورة.
                                  return Positioned(
                                    left: pinLeft(px, c.maxWidth, 26),
                                    top: pinTop(py, c.maxHeight, 26),
                                    child: _Pin(number: k + 1),
                                  );
                                },
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
                if (!single) ...[
                  if (_index < photos.length - 1)
                    Positioned(
                      left: 6,
                      top: 0,
                      bottom: 0,
                      child: Center(
                        child: _RailArrow(
                          icon: Icons.chevron_right,
                          label: AppLocalizations.of(context).nextPhoto,
                          onTap: () => _go(_index + 1),
                        ),
                      ),
                    ),
                  if (_index > 0)
                    Positioned(
                      right: 6,
                      top: 0,
                      bottom: 0,
                      child: Center(
                        child: _RailArrow(
                          icon: Icons.chevron_left,
                          label: AppLocalizations.of(context).previousPhoto,
                          onTap: () => _go(_index - 1),
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
        if (!single) ...[
          const SizedBox(height: AppSpace.s6),
          Row(
            children: [
              Text(
                AppLocalizations.of(context).photoOfCount(
                  AppFormats.of(AppLocalizations.of(context).localeName)
                      .digits(_index + 1),
                  AppFormats.of(AppLocalizations.of(context).localeName)
                      .digits(photos.length),
                ),
                style: AppText.of(context).caption
                    .copyWith(color: AppColors.muted)
                    .copyWith(color: AppColors.disabledText),
              ),
              const Spacer(),
              for (var i = 0; i < photos.length; i++)
                Container(
                  width: i == _index ? 18 : 6,
                  height: 6,
                  margin: const EdgeInsetsDirectional.only(start: 4),
                  decoration: BoxDecoration(
                    color: i == _index ? AppColors.primary : AppColors.oak400,
                    borderRadius: BorderRadius.circular(AppRadius.hintBar),
                  ),
                ),
            ],
          ),
        ],
        const SizedBox(height: AppSpace.s8),
        if (totalAnnotations == 0)
          Text(
            AppLocalizations.of(context).noPhotoComments,
            style: AppText.of(context).caption
                .copyWith(color: AppColors.muted)
                .copyWith(color: AppColors.disabledText),
          )
        else
          _PhotoAnnotations(photo: photos[_index]),
      ],
    );
  }
}

class _Pin extends StatelessWidget {
  const _Pin({required this.number});
  final int number;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        color: AppColors.primary,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
      ),
      alignment: Alignment.center,
      child: Text(
        '$number',
        style: AppText.of(context).caption
            .copyWith(color: AppColors.muted)
            .copyWith(color: AppColors.onAccent),
      ),
    );
  }
}

class _RailArrow extends StatelessWidget {
  const _RailArrow({
    required this.icon,
    required this.onTap,
    required this.label,
  });
  final IconData icon;
  final VoidCallback onTap;

  /// الاسم اللي قارئ الشاشة بيقوله. الزر أيقونة سهم بس.
  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.12),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Icon(icon, size: AppIconSize.lg, color: AppColors.primary),
        ),
      ),
    );
  }
}

class _PhotoAnnotations extends StatelessWidget {
  const _PhotoAnnotations({required this.photo});
  final Map<String, dynamic> photo;

  @override
  Widget build(BuildContext context) {
    final annotations = ((photo['annotations'] as List?) ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    if (annotations.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: AppSpace.s8),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            AppLocalizations.of(context).commentsOnThisPhoto,
            style: AppText.of(context).caption
                .copyWith(color: AppColors.muted)
                .copyWith(color: AppColors.disabledText),
          ),
        ),
        const SizedBox(height: AppSpace.s6),
        for (var i = 0; i < annotations.length; i++) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.s6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 22,
                  height: 22,
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '${i + 1}',
                    style: AppText.of(context).caption
                        .copyWith(color: AppColors.muted)
                        .copyWith(color: AppColors.onAccent),
                  ),
                ),
                const SizedBox(width: AppSpace.s8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        annotations[i]['text'] as String? ?? '',
                        style: AppText.of(context).caption
                            .copyWith(color: AppColors.muted)
                            .copyWith(color: AppColors.muted),
                      ),
                      Builder(
                        builder: (_) {
                          final reply =
                              (annotations[i]['reply'] as String? ?? '').trim();
                          if (reply.isEmpty) {
                            return const SizedBox.shrink();
                          }
                          return Padding(
                            padding: const EdgeInsets.only(top: AppSpace.s2),
                            child: Text(
                              AppLocalizations.of(context).yourReply(reply),
                              style: AppText.of(context).caption
                                  .copyWith(color: AppColors.muted)
                                  .copyWith(color: AppColors.muted),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _ReviewFooter extends ConsumerStatefulWidget {
  const _ReviewFooter({
    required this.requestId,
    required this.conversationId,
    required this.hasReplies,
    required this.onRequestQuote,
  });
  final String requestId;
  final String? conversationId;
  final bool hasReplies;
  final Future<void> Function() onRequestQuote;

  @override
  ConsumerState<_ReviewFooter> createState() => _ReviewFooterState();
}

class _ReviewFooterState extends ConsumerState<_ReviewFooter> {
  bool get _sending =>
      ref.watch(orderReviewFlowProvider(widget.requestId)).sending;

  Future<void> _send() async {
    if (_sending) return;
    final result = await ref
        .read(orderReviewFlowProvider(widget.requestId).notifier)
        .sendReplies();
    if (!mounted) return;
    if (result.failure != null) {
      showOmranToast(context, result.failure!.message);
    } else if (result.sent > 0) {
      showOmranToast(context, AppLocalizations.of(context).repliesReachedExpert);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 9, 16, 12),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.hairline)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // fixed-height hint line so the buttons never shift
            SizedBox(
              height: 18,
              child: Center(
                child: widget.hasReplies
                    ? Text(
                        AppLocalizations.of(context).repliesSentTogether,
                        textAlign: TextAlign.center,
                        style: AppText.of(context).caption
                            .copyWith(color: AppColors.muted)
                            .copyWith(color: AppColors.muted),
                      )
                    : null,
              ),
            ),
            Row(
              children: [
                AppButtonSecondary(
                  label: AppLocalizations.of(context).openChatWithExpert,
                  icon: Icons.phone_outlined,
                  expand: false,
                  onPressed: () {
                    final id = widget.conversationId;
                    // محادثة بعينها = صفحة (push). تاب المحادثات نفسه = تبديل
                    // تاب (go): الـpush لمسار تاب بيحط الـshell مرتين في
                    // الستاك بنفس المفتاح وبيوقع الـNavigator.
                    if (id != null) {
                      context.push('/chat/$id');
                    } else {
                      context.go('/chat');
                    }
                  },
                ),
                const SizedBox(width: AppSpace.s8),
                Expanded(
                  child: widget.hasReplies
                      ? AppButton(
                          label: AppLocalizations.of(context).sendMyComment,
                          loading: _sending,
                          onPressed: _send,
                        )
                      : const _DisabledSend(),
                ),
              ],
            ),
            const SizedBox(height: AppSpace.s8),
            AppButtonSecondary(
              label: AppLocalizations.of(context).requestQuoteAction,
              icon: Icons.description_outlined,
              onPressed: () => widget.onRequestQuote(),
            ),
          ],
        ),
      ),
    );
  }
}

/// «إرسال تعليقي للفني» قبل أي رد محفوظ: باين بس مش زرار.
class _DisabledSend extends StatelessWidget {
  const _DisabledSend();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 48,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.cardBottom,
        borderRadius: BorderRadius.circular(AppRadius.banner),
      ),
      child: Text(
        AppLocalizations.of(context).sendMyComment,
        style: AppText.of(context).caption
            .copyWith(color: AppColors.muted)
            .copyWith(color: AppColors.disabledText),
      ),
    );
  }
}

class _ChangeCard extends StatelessWidget {
  const _ChangeCard({
    required this.change,
    required this.busy,
    required this.onRespond,
  });
  final Map<String, dynamic> change;
  final bool busy;
  final Future<void> Function(String, bool) onRespond;

  @override
  Widget build(BuildContext context) {
    final state = change['state'] as String?;
    final (chip, fg, bg) = switch (state) {
      'accepted' => (AppLocalizations.of(context).editedLabel, AppColors.success, AppColors.successTint),
      'declined' => (AppLocalizations.of(context).backToOriginalSize, AppColors.muted, AppColors.cardTop),
      _ => (AppLocalizations.of(context).waitingYourApproval, AppColors.warning, AppColors.warningTint),
    };
    final saving = asNum(change['saving_egp']);
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: const BorderDirectional(
          start: BorderSide(color: AppColors.accent, width: 3),
          top: BorderSide(color: AppColors.hairline),
          end: BorderSide(color: AppColors.hairline),
          bottom: BorderSide(color: AppColors.hairline),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s13, vertical: AppSpace.s12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                AppLocalizations.of(context).changeRequested,
                style: AppText.of(
                  context,
                ).sectionTitle.copyWith(color: AppColors.heading),
              ),
              const Spacer(),
              JourneyChip(label: chip, fg: fg, bg: bg),
            ],
          ),
          const SizedBox(height: AppSpace.x2),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(text: AppLocalizations.of(context).changeSizeFrom),
                TextSpan(
                  text: change['from'] as String? ?? '',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                TextSpan(text: AppLocalizations.of(context).changeSizeTo),
                TextSpan(
                  text: change['to'] as String? ?? '',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                if (saving != null) ...[
                  TextSpan(
                    text: AppLocalizations.of(context).changeSizeSaving,
                  ),
                  TextSpan(
                    text: AppFormats.of(
                      AppLocalizations.of(context).localeName,
                    ).egp(saving),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ],
              ],
            ),
            style: AppText.of(context).caption
                .copyWith(color: AppColors.muted)
                .copyWith(color: AppColors.muted),
          ),
          const SizedBox(height: AppSpace.s6),
          const Divider(height: 1, color: AppColors.rowLine),
          const SizedBox(height: AppSpace.s6),
          Text(
            AppLocalizations.of(context).noChangeIfRejected,
            style: AppText.of(context).caption
                .copyWith(color: AppColors.muted)
                .copyWith(color: AppColors.disabledText),
          ),
          if (state == 'pending' || state == null) ...[
            const SizedBox(height: AppSpace.s10),
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: AppButton(
                    label: AppLocalizations.of(context).agreeToChange,
                    loading: busy,
                    onPressed: () => onRespond(change['id'] as String, true),
                  ),
                ),
                const SizedBox(width: AppSpace.s8),
                Expanded(
                  child: AppButtonSecondary(
                    label: AppLocalizations.of(context).rejectChange,
                    onPressed: busy
                        ? null
                        : () => onRespond(change['id'] as String, false),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
