import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import '../../../widgets/omran_kit.dart';

/// رسالة واحدة بشكل جاهز للعرض.
class OmranChatMessage {
  const OmranChatMessage({
    required this.text,
    required this.mine,
    this.time,
  });

  final String text;
  final bool mine;
  final String? time;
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
    this.dayLabel,
    this.closedNote,
    this.sending = false,
  });

  final List<OmranChatMessage> messages;
  final TextEditingController controller;
  final VoidCallback onSend;
  final VoidCallback? onAttach;
  final String? dayLabel;

  /// لو المحادثة مقفولة: سطر واحد مكان شريط الكتابة.
  final String? closedNote;
  final bool sending;

  @override
  State<ChatView> createState() => _ChatViewState();
}

class _ChatViewState extends State<ChatView> {
  final ScrollController _scroll = ScrollController();

  @override
  void didUpdateWidget(covariant ChatView old) {
    super.didUpdateWidget(old);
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

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: ListView.separated(
            controller: _scroll,
            padding: const EdgeInsets.fromLTRB(
              AppSpace.screenPadding,
              AppSpace.s12,
              AppSpace.screenPadding,
              AppSpace.s16,
            ),
            itemCount: widget.messages.length + (widget.dayLabel == null ? 0 : 1),
            separatorBuilder: (_, __) => const SizedBox(height: AppSpace.s8),
            itemBuilder: (context, i) {
              if (widget.dayLabel != null && i == 0) {
                return Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: AppSpace.s9, vertical: AppSpace.s3),
                    decoration: BoxDecoration(
                      color: AppColors.cardBottom.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: Text(widget.dayLabel!,
                        style: AppText.of(context)
                            .tiny
                            .copyWith(fontSize: AppFont.meta)),
                  ),
                );
              }
              final m = widget.messages[
                  widget.dayLabel == null ? i : i - 1];
              return OmranChatBubble(text: m.text, mine: m.mine, time: m.time);
            },
          ),
        ),
        if (widget.closedNote != null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.screenPadding, vertical: AppSpace.s12),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(top: BorderSide(color: AppColors.hairline)),
            ),
            child: Text(
              widget.closedNote!,
              textAlign: TextAlign.center,
              style: AppText.of(context).caption.copyWith(color: AppColors.muted),
            ),
          )
        else
          OmranComposer(
            controller: widget.controller,
            onSend: widget.onSend,
            onAttach: widget.onAttach,
            enabled: !widget.sending,
          ),
      ],
    );
  }
}
