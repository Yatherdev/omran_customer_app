import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config_numbers.dart';
import '../../../core/formatters.dart';
import '../../../data/chat_repository.dart';
import '../../../data/models.dart';
import '../../../core/theme/theme.dart';
import '../../../widgets/app_image.dart';

/// وسم حالة المحادثة: النص واللون في مكان واحد.
(String, Color) chatStatusLabel(String? status) => switch (status) {
      'waiting_customer' => ('مستنيين ردك', AppColors.brandOrange),
      'waiting_staff' => ('مع الفريق', AppColors.accent),
      'resolved' => ('اتحلّت', AppColors.success),
      'closed' => ('المحادثة اتقفلت', AppColors.disabledText),
      _ => ('مفتوحة', AppColors.accent),
    };

/// فاصل اليوم: «النهاردة» / «أمس» / التاريخ.
class ChatDatePill extends StatelessWidget {
  const ChatDatePill({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: AppSpace.x3),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.x3,
          vertical: AppSpace.x1,
        ),
        decoration: BoxDecoration(
          color: AppColors.inputFill,
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: Text(label, style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.muted)),
      ),
    );
  }
}

/// سطر النظام: «تم تعيين الخبير أحمد على طلبك».
class ChatSystemLine extends StatelessWidget {
  const ChatSystemLine({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.x2),
      child: Center(
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.muted),
        ),
      ),
    );
  }
}

/// فقاعة رسالة واحدة: نص، أو صورة بمقاس، أو ملف PDF، أو سطر نظام.
/// مفيش كارت عرض سعر ولا دفع جوه الشات — الكلام بس.
class ChatMessageBubble extends ConsumerWidget {
  const ChatMessageBubble({super.key, required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (message.kind == 'system') {
      return ChatSystemLine(text: message.body ?? '');
    }
    if (message.mediaPath != null && message.mediaPath!.isNotEmpty) {
      return _AttachmentBubble(message: message);
    }
    return _TextBubble(message: message);
  }
}

const double _maxBubbleWidthFactor = 0.78;

BorderRadius _bubbleRadius({required bool mine, bool media = false}) {
  final big = Radius.circular(media ? 14 : AppRadius.card);
  final tail = Radius.circular(6);
  return BorderRadius.only(
    topLeft: big,
    topRight: big,
    bottomLeft: mine ? tail : big,
    bottomRight: mine ? big : tail,
  );
}

class _TextBubble extends StatelessWidget {
  const _TextBubble({required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final mine = message.mine;
    final maxWidth =
        MediaQuery.sizeOf(context).width * _maxBubbleWidthFactor;

    return Align(
      alignment: mine
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: AppSpace.x1),
        padding: const EdgeInsets.fromLTRB(
          AppSpace.x3,
          AppSpace.x2 + 2,
          AppSpace.x3,
          AppSpace.x1 + 2,
        ),
        constraints: BoxConstraints(maxWidth: maxWidth),
        decoration: BoxDecoration(
          color: mine ? AppColors.primary : AppColors.cardTop,
          border: mine ? null : Border.all(color: AppColors.hairline),
          borderRadius: _bubbleRadius(mine: mine),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message.body ?? '',
              style: AppText.of(context).body.copyWith(color: AppColors.body).copyWith(
                color: mine ? AppColors.white : AppColors.heading),
            ),
            const SizedBox(height: 2),
            _BubbleTime(message: message, mine: mine),
          ],
        ),
      ),
    );
  }
}

/// صورة أو ملف: نفس الفقاعة، بس جوه الصورة/كارت الملف والكابشن تحته.
class _AttachmentBubble extends ConsumerWidget {
  const _AttachmentBubble({required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mine = message.mine;
    final isImage = message.kind == 'image';
    final maxWidth =
        MediaQuery.sizeOf(context).width * (isImage ? 0.66 : 0.78);

    return Align(
      alignment: mine
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: AppSpace.x1),
        padding: EdgeInsets.all(isImage ? AppSpace.x1 + 2 : AppSpace.x2 + 2),
        constraints: BoxConstraints(maxWidth: maxWidth),
        decoration: BoxDecoration(
          color: mine ? AppColors.primary : AppColors.cardTop,
          border: mine ? null : Border.all(color: AppColors.hairline),
          borderRadius: _bubbleRadius(mine: mine, media: true),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Consumer(
              builder: (context, ref, _) => FutureBuilder<String>(
              future: ref.watch(chatAttachmentUrlProvider(message.mediaPath!).future),
              builder: (_, snap) {
                if (snap.hasError) {
                  return _attachmentError(context, mine);
                }
                final url = snap.data;
                if (url == null) {
                  return const SizedBox(
                    height: 96,
                    child: Center(
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  );
                }
                return isImage
                    ? _image(context, url)
                    : _fileCard(context, url, mine);
              },
            ),
            ),
            if ((message.body ?? '').trim().isNotEmpty) ...[
              const SizedBox(height: AppSpace.x2),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.x1,
                ),
                child: Text(
                  message.body!,
                  style: AppText.of(context).body.copyWith(color: AppColors.body).copyWith(
                    color: mine ? AppColors.white : AppColors.heading),
                ),
              ),
            ],
            const SizedBox(height: 2),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.x1),
              child: _BubbleTime(message: message, mine: mine),
            ),
          ],
        ),
      ),
    );
  }

  Widget _attachmentError(BuildContext context, bool mine) => Padding(
        padding: const EdgeInsets.all(AppSpace.x3),
        child: Text(
          'الملف مش متاح دلوقتي',
          style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(
            color: mine ? AppColors.onAccent : AppColors.muted,
          ),
        ),
      );

  Widget _image(BuildContext context, String url) {
    return Semantics(
      button: true,
      label: 'افتح الصورة',
      child: GestureDetector(
        onTap: () => showDialog<void>(
          context: context,
          builder: (_) => Dialog(
            backgroundColor: AppColors.page,
            child: InteractiveViewer(child: AppImage(url: url)),
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: AspectRatio(
            aspectRatio: 4 / 3,
            child: AppImage(url: url),
          ),
        ),
      ),
    );
  }

  /// كارت الملف: مربع أيقونة + اسم الملف + نوعه. الضغط بيفتح الملف.
  Widget _fileCard(BuildContext context, String url, bool mine) {
    final name = message.mediaPath!.split('/').last;
    final ext = name.contains('.') ? name.split('.').last.toUpperCase() : '';
    return InkWell(
      onTap: () => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
      child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: mine ? AppColors.accent : AppColors.inputFill,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            Icons.description_outlined,
            size: 20,
            color: mine ? AppColors.onAccent : AppColors.textBrown,
          ),
        ),
        const SizedBox(width: AppSpace.x2 + 2),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.of(context).body.copyWith(color: AppColors.body).copyWith(
                  color: mine ? AppColors.white : AppColors.heading),
              ),
              Text(
                ext.isEmpty ? 'ملف' : ext,
                style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(
                  color: mine ? AppColors.onAccent : AppColors.muted,
                ),
              ),
            ],
          ),
        ),
      ],
      ),
    );
  }
}

/// وقت الرسالة، وجنبها علامة التسليم في رسايلي.
class _BubbleTime extends StatelessWidget {
  const _BubbleTime({required this.message, required this.mine});

  final ChatMessage message;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    final read = message.readAt != null;
    final delivered = message.deliveredAt != null || read;
    final color = mine ? AppColors.onAccent : AppColors.muted;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          formatTimeAr(message.createdAt),
          style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(color: color),
        ),
        if (mine) ...[
          const SizedBox(width: 4),
          Icon(
            delivered ? Icons.done_all : Icons.done,
            size: 13,
            color: read ? AppColors.sage400 : color,
          ),
        ],
      ],
    );
  }
}

/// مؤشر الكتابة: تلات نقط في فقاعة صغيرة على ناحية الخبير.
class ChatTypingBubble extends StatelessWidget {
  const ChatTypingBubble({super.key});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: AppSpace.x1),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.x3,
          vertical: AppSpace.x2,
        ),
        decoration: BoxDecoration(
          color: AppColors.cardTop,
          border: Border.all(color: AppColors.hairline),
          borderRadius: _bubbleRadius(mine: false),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < 3; i++)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    color: AppColors.oak400,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            const SizedBox(width: AppSpace.x2),
            Text('بيكتب…', style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.muted)),
          ],
        ),
      ),
    );
  }
}

/// شريط الكتابة: مرفق، كاميرا، الحقل، إرسال.
class ChatComposer extends StatelessWidget {
  const ChatComposer({
    super.key,
    required this.controller,
    required this.sending,
    required this.onChanged,
    required this.onSend,
    required this.onImage,
    required this.onFile,
  });

  final TextEditingController controller;
  final bool sending;
  final ValueChanged<String> onChanged;
  final VoidCallback onSend;
  final VoidCallback onImage;
  final VoidCallback onFile;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.x3,
          AppSpace.x2,
          AppSpace.x3,
          AppSpace.x2,
        ),
        child: Row(
          children: [
            _RoundButton(
              icon: Icons.attach_file,
              onTap: sending ? null : onFile,
            ),
            const SizedBox(width: AppSpace.x2),
            _RoundButton(
              icon: Icons.camera_alt_outlined,
              onTap: sending ? null : onImage,
            ),
            const SizedBox(width: AppSpace.x2),
            Expanded(
              child: Container(
                height: 48,
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.x4),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  border: Border.all(color: AppColors.hairline),
                ),
                // الحقل بيملا البلية البيضا كلها: من غير Center بيسحب
                // لعرضه الكامل، وfilled: false بيمنع البلية الجوانية الرمادية.
                child: TextField(
                  controller: controller,
                  textInputAction: TextInputAction.send,
                  onChanged: onChanged,
                  onSubmitted: (_) => onSend(),
                  style: AppText.of(context).body.copyWith(color: AppColors.body).copyWith(
                    color: AppColors.heading,
                  ),
                  // بلا إطار من الثيم: البلية البيضا برّا هي الإطار الوحيد.
                  decoration: InputDecoration(
                    isDense: true,
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    hintText: 'اكتب رسالتك...',
                    hintStyle: AppText.of(context).body.copyWith(color: AppColors.body).copyWith(
                      color: AppColors.disabledText,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpace.x2),
            _SendButton(sending: sending, onTap: sending ? null : onSend),
          ],
        ),
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: const CircleBorder(side: BorderSide(color: AppColors.hairline)),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Icon(icon, size: 21, color: AppColors.textBrown),
        ),
      ),
    );
  }
}

class _SendButton extends StatelessWidget {
  const _SendButton({required this.sending, required this.onTap});

  final bool sending;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.primary,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Center(
            child: sending
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.white,
                    ),
                  )
                : const Icon(Icons.send_rounded,
                    size: 20, color: AppColors.onAccent),
          ),
        ),
      ),
    );
  }
}

/// سطر الحالة تحت الهيدر: نقطة + الحالة + مدة الرد المتوقعة من إعدادات
/// الورشة (ولو مش متظبطة، السطر بيختفي).
class ChatStatusLine extends StatelessWidget {
  const ChatStatusLine({super.key, this.status, this.responseHours});

  final String? status;
  final int? responseHours;

  @override
  Widget build(BuildContext context) {
    final (label, color) = chatStatusLabel(status);
    final hours = responseHours;
    final response = hours == null
        ? null
        : 'الرد عادةً في خلال ${hours == 1 ? 'ساعة' : hoursPhrase(hours)}';

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.x2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: AppSpace.x1 + 2),
          Text(
            label,
            style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(
              color: color),
          ),
          if (response != null) ...[
            Text(' · ', style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.muted)),
            Flexible(
              child: Text(
                response,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.muted),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
