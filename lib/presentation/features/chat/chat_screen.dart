import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../../data/chat_repository.dart';
import '../../../data/models.dart';
import '../../../data/request_repository.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/feedback.dart';
import '../../widgets/overlays.dart';
import '../../../data/realtime_db_tick.dart';
import '../../../core/error_log.dart';

final _messagesProvider = FutureProvider.family<List<ChatMessage>, String>(
  (ref, conversationId) {
    ref.watch(realtimeDbTickProvider);
    return ref.watch(chatRepositoryProvider).fetchMessages(conversationId);
  },
);

final _conversationProvider =
    FutureProvider.family<Conversation?, String>(
  (ref, conversationId) {
    ref.watch(realtimeDbTickProvider);
    return ref.watch(chatRepositoryProvider).fetchConversation(conversationId);
  },
);

/// Order summary for the chat header.
final _orderSummaryProvider =
    FutureProvider.family<Map<String, dynamic>?, String?>(
  (ref, requestId) => requestId == null
      ? Future.value()
      : ref.watch(requestRepositoryProvider).fetchRequest(requestId),
);

const _topics = [
  ('payment', 'مشكلة في الدفع', Icons.payments_outlined),
  ('change_request', 'طلب تغيير', Icons.edit_note),
  ('delivery', 'التسليم والاستلام', Icons.local_shipping_outlined),
  ('complaint', 'شكوى', Icons.report_problem_outlined),
  ('other', 'استفسار', Icons.chat_bubble_outline),
];

/// نص شيب الموضوع — بيتحط في الرسالة بدل ما تتبعت فاضية.
String? _topicLabel(String? key) {
  if (key == null) return null;
  for (final (k, label, _) in _topics) {
    if (k == key) return label;
  }
  return null;
}

/// C10 Chat — Amazon-style support conversation tied to the order.
class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key, required this.conversationId});

  final String conversationId;

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  bool _sending = false;

  /// Stable idempotency key: generated once per composed message and reused
  /// on retry, cleared on success so the next message gets a fresh id.
  String? _pendingMsgId;
  String? _pendingFileMsgId;
  static const _uuid = Uuid();

  String get _uid => Supabase.instance.client.auth.currentUser?.id ?? '';
  RealtimeChannel? _msgChannel;
  RealtimeChannel? _typingChannel;
  Timer? _typingDebounce;
  bool _staffTyping = false;

  @override
  void initState() {
    super.initState();
    _subscribe();
    // receipts: delivered on open, read once messages render
    final repo = ref.read(chatRepositoryProvider);
    repo.markDelivered(widget.conversationId);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      repo.markRead(widget.conversationId);
      ref.invalidate(_messagesProvider(widget.conversationId));
    });
  }

  void _subscribe() {
    final client = Supabase.instance.client;
    _msgChannel = client
        .channel('chat-msgs-${widget.conversationId}')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'messages',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'conversation_id',
            value: widget.conversationId,
          ),
          callback: (_) {
            ref.invalidate(_messagesProvider(widget.conversationId));
            ref.invalidate(_conversationProvider(widget.conversationId));
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'conversations',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'id',
            value: widget.conversationId,
          ),
          callback: (_) =>
              ref.invalidate(_conversationProvider(widget.conversationId)),
        );
    _msgChannel!.subscribe();

    // typing via presence — staff app uses the same channel name
    _typingChannel = client.channel('typing-${widget.conversationId}');
    _typingChannel!.onPresenceSync((payload) {
      final myUid = client.auth.currentUser?.id ?? '';
      final typing = _typingChannel!.presenceState().any((state) =>
          state.presences.any((p) =>
              p.payload['typing'] == true && p.payload['uid'] != myUid));
      if (typing != _staffTyping && mounted) {
        setState(() => _staffTyping = typing);
      }
    });
    _typingChannel!.subscribe((status, [error]) {
      if (status == RealtimeSubscribeStatus.subscribed) {
        _typingChannel!.track({'typing': false, 'uid': _uid});
      }
    });
  }

  void _onTyping() {
    _typingChannel?.track({'typing': true, 'uid': _uid});
    _typingDebounce?.cancel();
    _typingDebounce = Timer(const Duration(seconds: 3), () {
      _typingChannel?.track({'typing': false, 'uid': _uid});
    });
  }

  @override
  void dispose() {
    _typingDebounce?.cancel();
    _msgChannel?.unsubscribe();
    _typingChannel?.unsubscribe();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send({String? topic}) async {
    final text = _input.text.trim();
    if ((text.isEmpty && topic == null) || _sending) return;
    setState(() => _sending = true);
    // شيب الموضوع بيبعت رسالة بنص الموضوع — مفيش رسالة فاضية في الشات.
    final body = text.isNotEmpty ? text : (_topicLabel(topic) ?? 'محتاج مساعدة');
    final clientMsgId = _pendingMsgId ??= _uuid.v4();
    try {
      await ref.read(chatRepositoryProvider).sendMessage(
            widget.conversationId,
            body,
            topic: topic,
            clientMsgId: clientMsgId,
          );
      _pendingMsgId = null;
      _input.clear();
      _typingChannel?.track({'typing': false});
      ref.invalidate(_messagesProvider(widget.conversationId));
      _scrollToEnd();
    } catch (e) {
      logError('chat_screen._send', e);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('الرسالة مترسلتش، جرّب تاني')),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _pickImage() async {
    final x = await ImagePicker()
        .pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (x == null) return;
    await _sendFile(File(x.path), kind: 'image');
  }

  Future<void> _pickFile() async {
    final r = await FilePicker.pickFiles(withData: false);
    final path = r?.files.single.path;
    if (path == null) return;
    await _sendFile(File(path), kind: 'file');
  }

  Future<void> _sendFile(File file, {required String kind}) async {
    setState(() => _sending = true);
    final clientMsgId = _pendingFileMsgId ??= _uuid.v4();
    try {
      await ref.read(chatRepositoryProvider).sendAttachment(
            widget.conversationId,
            file,
            kind: kind,
            clientMsgId: clientMsgId,
          );
      _pendingFileMsgId = null;
      ref.invalidate(_messagesProvider(widget.conversationId));
      _scrollToEnd();
    } catch (e) {
      logError('chat_screen._sendFile', e);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('الملف مترفعش، جرّب تاني')),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _rate(int stars) async {
    try {
      await ref
          .read(chatRepositoryProvider)
          .rateConversation(widget.conversationId, stars);
      ref.invalidate(_conversationProvider(widget.conversationId));
      if (mounted) showAppToast(context, 'شكراً لتقييمك');
    } catch (e) {
      logError('chat_screen._rate', e);
      if (mounted) showAppToast(context, 'التقييم اتسجل قبل كده');
    }
  }

  @override
  Widget build(BuildContext context) {
    final conv = ref.watch(_conversationProvider(widget.conversationId));
    final messages = ref.watch(_messagesProvider(widget.conversationId));
    final convData = conv.valueOrNull;
    final closed = convData?.status == 'closed';

    return Scaffold(
      appBar: AppBar(
        title: _HeaderTitle(conversation: convData),
        bottom: convData == null
            ? null
            : PreferredSize(
                preferredSize: const Size.fromHeight(28),
                child: _StatusStrip(status: convData.status),
              ),
      ),
      body: Column(
        children: [
          Expanded(
            child: messages.when(
              loading: () =>
                  const Center(child: CircularProgressIndicator()),
              error: (_, __) => AppErrorState(
                title: 'مش قادرين نحمّل الرسائل',
                onRetry: () => ref
                    .invalidate(_messagesProvider(widget.conversationId)),
              ),
              data: (items) {
                _scrollToEnd();
                if (items.isEmpty) {
                  return _TopicPicker(onPick: (t) => _send(topic: t));
                }
                return ListView.builder(
                  controller: _scroll,
                  padding: const EdgeInsets.all(AppSpacing.screenPadding),
                  itemCount: items.length + (_staffTyping ? 1 : 0),
                  itemBuilder: (_, i) {
                    if (i == items.length) {
                      return const _TypingBubble();
                    }
                    return _MessageBubble(message: items[i]);
                  },
                );
              },
            ),
          ),
          if (closed && convData?.rating == null)
            _RatingBar(onRate: _rate),
          if (!closed) _Composer(
            controller: _input,
            sending: _sending,
            onChanged: (_) => _onTyping(),
            onSend: _send,
            onImage: _pickImage,
            onFile: _pickFile,
          ),
        ],
      ),
    );
  }
}

// -- header -------------------------------------------------------------------

class _HeaderTitle extends ConsumerWidget {
  const _HeaderTitle({required this.conversation});
  final Conversation? conversation;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final requestId = conversation?.requestId;
    final req = ref.watch(_orderSummaryProvider(requestId)).valueOrNull;
    final title = (req?['categories'] as Map?)?['name_ar'] as String? ??
        'محادثة مع الفريق';
    final orderNo = req?['order_number'] as String?;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppText.bodyMedium, maxLines: 1),
        if (orderNo != null)
          Text('طلب $orderNo', style: AppText.tiny),
      ],
    );
  }
}

class _StatusStrip extends StatelessWidget {
  const _StatusStrip({required this.status});
  final String status;

  static const _map = {
    'open': ('مفتوحة', AppColors.success),
    'waiting_customer': ('مستنيين ردك', AppColors.warning),
    'waiting_staff': ('مع الفريق', AppColors.accent),
    'resolved': ('اتحلّت', AppColors.success),
    'closed': ('مغلقة', AppColors.disabledText),
  };

  @override
  Widget build(BuildContext context) {
    final (label, color) = _map[status] ?? (status, AppColors.muted);
    return Container(
      color: AppColors.background,
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(label, style: AppText.tiny.copyWith(color: color)),
        ],
      ),
    );
  }
}

// -- topic picker --------------------------------------------------------------

class _TopicPicker extends StatelessWidget {
  const _TopicPicker({required this.onPick});
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.screenPadding),
      children: [
        Text('إيه اللي محتاج مساعدة فيه؟', style: AppText.section),
        const SizedBox(height: AppSpacing.x1),
        Text('اختار الموضوع وهيفتحلك الشات', style: AppText.caption),
        const SizedBox(height: AppSpacing.x4),
        Wrap(
          spacing: AppSpacing.x2,
          runSpacing: AppSpacing.x2,
          children: [
            for (final (key, label, icon) in _topics)
              ActionChip(
                avatar: Icon(icon, size: 18, color: AppColors.textBrown),
                label: Text(label),
                onPressed: () => onPick(key),
              ),
          ],
        ),
      ],
    );
  }
}

// -- bubbles -------------------------------------------------------------------

class _MessageBubble extends ConsumerWidget {
  const _MessageBubble({required this.message});
  final ChatMessage message;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (message.kind == 'system') {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.x2),
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.x3, vertical: AppSpacing.x1),
            decoration: BoxDecoration(
              color: AppColors.inputFill,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(message.body ?? '', style: AppText.tiny),
          ),
        ),
      );
    }

    final mine = message.mine;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: AppSpacing.x1),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.x3,
          vertical: AppSpacing.x2,
        ),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        decoration: BoxDecoration(
          color: mine ? AppColors.oak600 : AppColors.white,
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (message.mediaPath != null) _Attachment(message: message),
            if (message.body != null && message.body!.trim().isNotEmpty)
              Text(
                message.body!,
                style: AppText.bodyMedium.copyWith(
                  color: mine ? AppColors.white : AppColors.deepText,
                ),
              ),
            if (mine) _Receipts(message: message),
          ],
        ),
      ),
    );
  }
}

class _Attachment extends ConsumerWidget {
  const _Attachment({required this.message});
  final ChatMessage message;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final path = message.mediaPath!;
    final isImage = message.kind == 'image';
    return FutureBuilder<String>(
      future: ref.watch(chatRepositoryProvider).attachmentUrl(path),
      builder: (_, snap) {
        final url = snap.data;
        if (url == null) {
          return const SizedBox(
              height: 80,
              child: Center(child: CircularProgressIndicator()));
        }
        if (isImage) {
          return GestureDetector(
            onTap: () => showDialog(
              context: context,
              builder: (_) => Dialog(
                child: InteractiveViewer(child: Image.network(url)),
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(url,
                  width: 200, fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) =>
                      const Icon(Icons.broken_image)),
            ),
          );
        }
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.attach_file, size: 18),
            const SizedBox(width: 6),
            Flexible(
              child: Text(path.split('/').last,
                  style: AppText.caption, maxLines: 1,
                  overflow: TextOverflow.ellipsis),
            ),
          ],
        );
      },
    );
  }
}

class _Receipts extends StatelessWidget {
  const _Receipts({required this.message});
  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final read = message.readAt != null;
    final delivered = message.deliveredAt != null || read;
    final icon = read
        ? Icons.done_all
        : delivered
            ? Icons.done_all
            : Icons.done;
    final color = read
        ? AppColors.success
        : delivered
            ? AppColors.white
            : AppColors.white.withValues(alpha: 0.6);
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Icon(icon, size: 14, color: color),
    );
  }
}

class _TypingBubble extends StatelessWidget {
  const _TypingBubble();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: AppSpacing.x1),
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.x3, vertical: AppSpacing.x2),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('بيكتب…', style: AppText.caption),
            const SizedBox(width: 6),
            const SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ],
        ),
      ),
    );
  }
}

// -- composer ------------------------------------------------------------------

class _Composer extends StatelessWidget {
  const _Composer({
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
  final void Function({String? topic}) onSend;
  final VoidCallback onImage;
  final VoidCallback onFile;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.x3, AppSpacing.x2, AppSpacing.x3, AppSpacing.x2),
        child: Row(
          children: [
            IconButton(
              onPressed: sending ? null : onImage,
              icon: const Icon(Icons.image_outlined),
              color: AppColors.textBrown,
            ),
            IconButton(
              onPressed: sending ? null : onFile,
              icon: const Icon(Icons.attach_file),
              color: AppColors.textBrown,
            ),
            Expanded(
              child: TextField(
                controller: controller,
                textInputAction: TextInputAction.send,
                onChanged: onChanged,
                onSubmitted: (_) => onSend(),
                decoration: const InputDecoration(hintText: 'اكتب رسالتك'),
              ),
            ),
            const SizedBox(width: AppSpacing.x2),
            IconButton.filled(
              onPressed: sending ? null : () => onSend(),
              icon: sending
                  ? const SizedBox(
                      width: 18, height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: AppColors.white))
                  : const Icon(Icons.send),
            ),
          ],
        ),
      ),
    );
  }
}

// -- rating --------------------------------------------------------------------

class _RatingBar extends StatelessWidget {
  const _RatingBar({required this.onRate});
  final ValueChanged<int> onRate;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.cardTop,
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.x4, vertical: AppSpacing.x3),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('المحادثة اتقفلت — قيّم الخدمة', style: AppText.bodyMedium),
          const SizedBox(height: AppSpacing.x2),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 1; i <= 5; i++)
                IconButton(
                  onPressed: () => onRate(i),
                  icon: const Icon(Icons.star_outline,
                      color: AppColors.warning),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
