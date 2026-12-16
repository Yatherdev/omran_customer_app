import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../../core/error_log.dart';
import '../../../core/formatters.dart';
import '../../../data/chat_repository.dart';
import '../../../data/models.dart';
import '../../../data/ops_config.dart';
import '../../../data/realtime_db_tick.dart';
import '../../../data/request_repository.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/feedback.dart';
import '../../widgets/overlays.dart';
import 'chat_widgets.dart';

final _messagesProvider =
    FutureProvider.autoDispose.family<List<ChatMessage>, String>(
  (ref, conversationId) {
    ref.watch(realtimeDbTickProvider);
    return ref.watch(chatRepositoryProvider).fetchMessages(conversationId);
  },
);

final _conversationProvider =
    FutureProvider.autoDispose.family<Conversation?, String>(
  (ref, conversationId) {
    ref.watch(realtimeDbTickProvider);
    return ref.watch(chatRepositoryProvider).fetchConversation(conversationId);
  },
);

/// ملخص الطلب اللي المحادثة بتاعته: الاسم، الرقم، الحالة.
final _orderSummaryProvider =
    FutureProvider.autoDispose.family<Map<String, dynamic>?, String?>(
  (ref, requestId) => requestId == null
      ? Future.value()
      : ref.watch(requestRepositoryProvider).fetchRequest(requestId),
);

/// الخبير المسؤول عن الطلب (اسمه في هيدر المحادثة).
final _expertProvider = FutureProvider.autoDispose.family<String?, String>(
  (ref, requestId) =>
      ref.watch(chatRepositoryProvider).fetchExpertName(requestId),
);

/// محادثة الطلب: نص، صورة، ملف PDF، مؤشر كتابة، وعلامة تسليم.
/// مفيش كارت عرض سعر ولا دفع جوه الشات — الكلام بس.
class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key, required this.conversationId});

  final String conversationId;

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen>
    with WidgetsBindingObserver {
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
  int _lastCount = -1;
  bool _markedRead = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _subscribe();
    // «اتسلّمت» بتتسجل بمجرد ما الشاشة تفتح، و«اتقرت» بعد ما الرسايل توصل
    // فعلاً (في build تحت) — عشان رسالة ما تتعلّمش مقروءة قبل ما يشوفها.
    unawaited(_markDelivered());
  }

  Future<void> _markDelivered() async {
    try {
      await ref.read(chatRepositoryProvider).markDelivered(
            widget.conversationId,
          );
    } catch (e) {
      logError('chat_screen._markDelivered', e);
    }
  }

  /// بتتنادي مرة واحدة بعد ما الرسايل تتحمّل: اللي اتشاف بيتعلّم مقروء.
  Future<void> _markReadOnce() async {
    if (_markedRead) return;
    _markedRead = true;
    try {
      await ref.read(chatRepositoryProvider).markRead(widget.conversationId);
      ref.invalidate(_messagesProvider(widget.conversationId));
    } catch (e) {
      _markedRead = false;
      logError('chat_screen._markReadOnce', e);
    }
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

    // typing via presence — the staff app tracks the same channel name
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

  /// رجوع من الخلفية: بنقرا الرسايل من جديد، لأن الشات مابيوصلهوش push.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.invalidate(_messagesProvider(widget.conversationId));
      ref.invalidate(_conversationProvider(widget.conversationId));
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _typingDebounce?.cancel();
    _msgChannel?.unsubscribe();
    _typingChannel?.unsubscribe();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    final clientMsgId = _pendingMsgId ??= _uuid.v4();
    try {
      await ref.read(chatRepositoryProvider).sendMessage(
            widget.conversationId,
            text,
            clientMsgId: clientMsgId,
          );
      _pendingMsgId = null;
      _input.clear();
      _typingChannel?.track({'typing': false, 'uid': _uid});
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
    try {
      final x = await ImagePicker()
          .pickImage(source: ImageSource.gallery, imageQuality: 85);
      if (x == null) return;
      await _sendFile(File(x.path), kind: 'image');
    } catch (e) {
      logError('chat_screen._pickImage', e);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('مقدرناش نفتح الصور، جرّب تاني')),
        );
      }
    }
  }

  Future<void> _pickFile() async {
    try {
      final r = await FilePicker.pickFiles(withData: false);
      final path = r?.files.single.path;
      if (path == null) return;
      await _sendFile(File(path), kind: 'file');
    } catch (e) {
      logError('chat_screen._pickFile', e);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('مقدرناش نفتح الملفات، جرّب تاني')),
        );
      }
    }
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
    final config = ref.watch(opsConfigProvider).valueOrNull ?? OpsConfig.empty;

    // أول ما الرسايل توصل، بنعلّمها مقروءة — مش قبل كده.
    ref.listen(_messagesProvider(widget.conversationId), (_, next) {
      if (next.hasValue && next.value!.isNotEmpty) {
        unawaited(_markReadOnce());
      }
    });

    return Scaffold(
      backgroundColor: AppColors.page,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            ChatHeader(conversation: convData),
            ChatStatusLine(
              status: convData?.status,
              responseHours: config.expectedResponseHours,
            ),
            const Divider(height: 1, color: AppColors.hairline),
            Expanded(
              child: messages.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, __) => Center(
                  child: AppErrorState(
                    title: 'مش قادرين نحمّل الرسائل',
                    onRetry: () => ref
                        .invalidate(_messagesProvider(widget.conversationId)),
                  ),
                ),
                data: (items) {
                  if (items.length != _lastCount) {
                    _lastCount = items.length;
                    _scrollToEnd();
                  }
                  if (items.isEmpty && !_staffTyping) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.x6),
                        child: Text(
                          'ابدأ الكلام مع الخبير المسؤول عن طلبك.',
                          textAlign: TextAlign.center,
                          style: AppText.body.copyWith(color: AppColors.muted),
                        ),
                      ),
                    );
                  }
                  final rows = _withDayPills(items);
                  return RefreshIndicator(
                    color: AppColors.primary,
                    backgroundColor: AppColors.surface,
                    onRefresh: () async {
                      ref.invalidate(_messagesProvider(widget.conversationId));
                      await ref
                          .read(_messagesProvider(widget.conversationId).future);
                    },
                    child: ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    controller: _scroll,
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screenPadding,
                      AppSpacing.x2,
                      AppSpacing.screenPadding,
                      AppSpacing.x4,
                    ),
                    itemCount: rows.length + (_staffTyping ? 1 : 0),
                    itemBuilder: (_, i) {
                      if (i >= rows.length) return const ChatTypingBubble();
                      final row = rows[i];
                      if (row is String) return ChatDatePill(label: row);
                      return ChatMessageBubble(message: row as ChatMessage);
                    },
                    ),
                  );
                },
              ),
            ),
            if (closed && convData?.rating == null) _RatingBar(onRate: _rate),
            if (!closed)
              ChatComposer(
                controller: _input,
                sending: _sending,
                onChanged: (_) => _onTyping(),
                onSend: _send,
                onImage: _pickImage,
                onFile: _pickFile,
              ),
          ],
        ),
      ),
    );
  }

  /// الرسايل مع فاصل اليوم: String = عنوان اليوم، ChatMessage = رسالة.
  List<Object> _withDayPills(List<ChatMessage> items) {
    final out = <Object>[];
    String? lastDay;
    for (final m in items) {
      final day = _dayKey(m.createdAt);
      if (day != lastDay) {
        out.add(_dayLabel(m.createdAt));
        lastDay = day;
      }
      out.add(m);
    }
    return out;
  }
}

String _dayKey(String iso) {
  final d = DateTime.tryParse(iso)?.toLocal();
  if (d == null) return iso;
  return '${d.year}-${d.month}-${d.day}';
}

String _dayLabel(String iso) {
  final d = DateTime.tryParse(iso)?.toLocal();
  if (d == null) return '';
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(d.year, d.month, d.day);
  final diff = today.difference(day).inDays;
  if (diff == 0) return 'النهاردة';
  if (diff == 1) return 'أمس';
  return formatDateAr(iso);
}

/// هيدر المحادثة: رجوع على اليمين، اسم الطلب في النص، وقايمة على الشمال.
class ChatHeader extends ConsumerWidget {
  const ChatHeader({super.key, required this.conversation});

  final Conversation? conversation;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final requestId = conversation?.requestId;
    final req = ref.watch(_orderSummaryProvider(requestId)).valueOrNull;
    final expert = requestId == null
        ? null
        : ref.watch(_expertProvider(requestId)).valueOrNull;
    final title =
        (req?['categories'] as Map?)?['name_ar'] as String? ?? 'محادثة الطلب';
    final orderNo = (req?['order_number'] as String?)?.trim() ?? '';

    final parts = <String>[
      if (orderNo.isNotEmpty) 'طلب ${ltrIsolate(orderNo)}',
      if (expert != null) 'الخبير $expert',
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.x3,
        AppSpacing.x2,
        AppSpacing.x3,
        AppSpacing.x2,
      ),
      child: Row(
        children: [
          ChatCircleButton(
            icon: Icons.chevron_right,
            onTap: () => Navigator.maybePop(context),
          ),
          Expanded(
            child: Column(
              children: [
                Text(
                  title,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.section.copyWith(fontSize: 17),
                ),
                if (parts.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    parts.join(' · '),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.caption.copyWith(color: AppColors.muted),
                  ),
                ],
              ],
            ),
          ),
          ChatCircleButton(
            icon: Icons.more_horiz,
            onTap: () => _showMenu(context, ref),
          ),
        ],
      ),
    );
  }

  void _showMenu(BuildContext context, WidgetRef ref) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.refresh, color: AppColors.textBrown),
              title: const Text('حدّث المحادثة'),
              onTap: () {
                Navigator.pop(ctx);
                ref.invalidate(_messagesProvider(conversation?.id ?? ''));
                ref.invalidate(_conversationProvider(conversation?.id ?? ''));
              },
            ),
            ListTile(
              leading: const Icon(Icons.report_gmailerrorred_outlined,
                  color: AppColors.textBrown),
              title: const Text('إبلاغ عن مشكلة'),
              onTap: () {
                Navigator.pop(ctx);
                context.push('/account/complaint');
              },
            ),
          ],
        ),
      ),
    );
  }
}

class ChatCircleButton extends StatelessWidget {
  const ChatCircleButton({super.key, required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: const CircleBorder(side: BorderSide(color: AppColors.hairline)),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 42,
          height: 42,
          child: Icon(icon, size: 20, color: AppColors.heading),
        ),
      ),
    );
  }
}

class _RatingBar extends StatelessWidget {
  const _RatingBar({required this.onRate});

  final ValueChanged<int> onRate;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.cardTop,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.x4,
        vertical: AppSpacing.x3,
      ),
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
                  icon: const Icon(
                    Icons.star_outline,
                    color: AppColors.warning,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
