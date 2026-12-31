import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import '../../../widgets/omran_kit.dart';
import '../../../core/ui_copy.dart';
import '../../../l10n/app_localizations.dart';

/// رسالة واحدة بشكل جاهز للعرض.
class OmranChatMessage {
  const OmranChatMessage({
    required this.text,
    required this.mine,
    this.time,
    this.image,
    this.fileName,
    this.fileSize,
    this.delivery,
    this.dayLabel,
  });

  final String text;
  final bool mine;
  final String? time;

  /// صورة مرفقة في الرسالة (من العميل أو من الخبير).
  final ImageProvider? image;

  /// ملف مرفق: الاسم والحجم (PDF مثلًا).
  final String? fileName;
  final String? fileSize;

  /// علامة التسليم للرسايل الصادرة: بتبعت / اتبعتت / اتسلّمت / اتقرأت.
  final OmranChatDelivery? delivery;

  /// فاصل اليوم («النهاردة» / «أمس» / التاريخ) — بيتحدد على أول رسالة في
  /// كل يوم وبس، والباقي null. الفيو بيعرض الفاصل قبل الرسالة اللي معاها
  /// label، فمفيش فاصل واحد في أول القايمة.
  final String? dayLabel;
}

/// «المحادثة مع الخبير» على السلم: فقاعات، فاصل يوم، وشريط كتابة.
/// الشاشة بتبعت الرسايل جاهزة وبتمسك الإرسال والرفع.
class ChatView extends StatefulWidget {
  const ChatView({
    super.key,
    required this.messages,
    required this.controller,
    required this.onSend,
    this.onAttach,
    this.closedNote,
    this.sending = false,
    this.typing = false,
    this.typingLabel,
    this.olderCount = 0,
    this.hasOlder = false,
    this.loadingOlder = false,
    this.onLoadOlder,
  });

  final List<OmranChatMessage> messages;

  /// عدد الرسايل الأقدم اللي اتحمّلت — بيتغير لما نحط صفحة فوق، والفيو
  /// بيفضل مكانه بدل ما ينزل لآخر المحادثة.
  final int olderCount;

  /// فيه رسايل أقدم من اللي معروض؟ مفيش زرار خالص لو مفيش.
  final bool hasOlder;
  final bool loadingOlder;
  final VoidCallback? onLoadOlder;
  final TextEditingController controller;
  final VoidCallback onSend;
  final VoidCallback? onAttach;

  /// لو المحادثة مقفولة: سطر واحد مكان شريط الكتابة.
  final String? closedNote;
  final bool sending;

  /// مؤشر الكتابة: بيظهر مكانه في آخر المحادثة على ناحية الخبير.
  final bool typing;
  final String? typingLabel;

  @override
  State<ChatView> createState() => _ChatViewState();
}

class _ChatViewState extends State<ChatView> {
  final ScrollController _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    // أول بناء: ننزل على آخر رسالة بعد ما القايمة تتقيس (من غير أنيميشن).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      _scroll.jumpTo(_scroll.position.maxScrollExtent);
    });
  }

  @override
  void didUpdateWidget(covariant ChatView old) {
    super.didUpdateWidget(old);
    if (widget.olderCount > old.olderCount) {
      // صفحة أقدم اتحطت فوق: بنزحزح القايمة بنفس الطول اللي اتضاف عشان
      // العميل يفضل واقف على نفس الرسالة اللي كان بيقراها.
      final before =
          _scroll.hasClients ? _scroll.position.maxScrollExtent : 0.0;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_scroll.hasClients) return;
        final added = _scroll.position.maxScrollExtent - before;
        if (added <= 0) return;
        _scroll.jumpTo(
          (_scroll.offset + added).clamp(0.0, _scroll.position.maxScrollExtent),
        );
      });
      return;
    }
    if (widget.messages.length != old.messages.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) {
          _scroll.animateTo(
            _scroll.position.maxScrollExtent,
            duration: AppDuration.base,
            curve: Curves.easeOut,
          );
        }
      });
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// الرسائل اللي ليها نص: رسالة مرفق من غير كلام مش ليها حاجة تتعرض.
  List<OmranChatMessage> get _visible =>
      widget.messages.where((m) => m.text.trim().isNotEmpty).toList();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: ListView.separated(
            controller: _scroll,
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppSpace.screenPadding,
              AppSpace.s12,
              AppSpace.screenPadding,
              AppSpace.s16,
            ),
            itemCount:
                _visible.length + (widget.typing ? 1 : 0) +
                (widget.hasOlder ? 1 : 0),
            separatorBuilder: (_, __) => const SizedBox(height: AppSpace.s8),
            itemBuilder: (context, i) {
              var index = i;
              if (widget.hasOlder) {
                if (index == 0) {
                  return _OlderMessagesControl(
                    loading: widget.loadingOlder,
                    onTap: widget.onLoadOlder,
                  );
                }
                index -= 1;
              }
              if (widget.typing && index == _visible.length) {
                return _TypingBubble(
                  label:
                      widget.typingLabel ??
                      uiCopy(
                        AppLocalizations.of(context),
                        ar: 'الخبير بيكتب…',
                        en: 'The expert is typing…',
                      ),
                );
              }
              final m = _visible[index];
              // المحادثة نصّية: المرفقات مش بتتعرض (لا اللي جاية من الخبراء
              // ولا القديمة).
              final bubble = OmranChatBubble(
                text: m.text,
                mine: m.mine,
                time: m.time,
                delivery: m.delivery,
              );
              if (m.dayLabel == null) return bubble;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(child: _DayChip(label: m.dayLabel!)),
                  const SizedBox(height: AppSpace.s8),
                  bubble,
                ],
              );
            },
          ),
        ),
        if (widget.closedNote != null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.screenPadding,
              vertical: AppSpace.s12,
            ),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(top: BorderSide(color: AppColors.hairline)),
            ),
            child: Text(
              widget.closedNote!,
              textAlign: TextAlign.center,
              style: AppText.of(context).caption
                  .copyWith(color: AppColors.muted)
                  .copyWith(color: AppColors.muted),
            ),
          )
        else
          OmranComposer(
            controller: widget.controller,
            onSend: widget.onSend,
            onAttach: null,
            enabled: !widget.sending,
          ),
      ],
    );
  }
}

/// فقاعة مؤشر الكتابة: ثلاث نقط بنفس لون فقاعة الخبير.
class _TypingBubble extends StatelessWidget {
  const _TypingBubble({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.s11,
          vertical: AppSpace.s9,
        ),
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border.all(color: AppColors.hairline),
          borderRadius: BorderRadiusDirectional.only(
            topStart: const Radius.circular(AppRadius.control),
            topEnd: const Radius.circular(AppRadius.control),
            bottomStart: const Radius.circular(5),
            bottomEnd: const Radius.circular(AppRadius.control),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < 3; i++) ...[
              if (i > 0) const SizedBox(width: AppSpace.s4),
              Container(
                width: AppSpace.s6,
                height: AppSpace.s6,
                decoration: const BoxDecoration(
                  color: AppColors.disabledText,
                  shape: BoxShape.circle,
                ),
              ),
            ],
            const SizedBox(width: AppSpace.s8),
            Text(
              label,
              style: AppText.of(
                context,
              ).caption.copyWith(color: AppColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}

/// فاصل اليوم في المحادثة. شكله زي ما هو: شريحة صغيرة على ناحية البداية.
class _DayChip extends StatelessWidget {
  const _DayChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.s9,
        vertical: AppSpace.s3,
      ),
      decoration: BoxDecoration(
        color: AppColors.cardBottom.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        label,
        style: AppText.of(context).caption.copyWith(color: AppColors.muted),
      ),
    );
  }
}

/// «الرسائل الأقدم»: سطر واحد فوق المحادثة، وبيظهر بس لما يبقى فيه أقدم.
class _OlderMessagesControl extends StatelessWidget {
  const _OlderMessagesControl({required this.loading, required this.onTap});

  final bool loading;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: TextButton(
        onPressed: loading ? null : onTap,
        child: loading
            ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Text(
                uiCopy(
                  AppLocalizations.of(context),
                  ar: 'الرسائل الأقدم',
                  en: 'Older messages',
                ),
                style: AppText.of(context)
                    .caption
                    .copyWith(color: AppColors.muted),
              ),
      ),
    );
  }
}
