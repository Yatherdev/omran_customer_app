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
import '../../../data/auth_repository.dart';
import '../../../data/chat_repository.dart';
import '../../../data/models.dart';
import '../../../data/ops_config.dart';
import '../../../data/realtime_db_tick.dart';
import '../../../data/request_repository.dart';
import '../../../widgets/app_loading_bar.dart';
import '../../../widgets/feedback.dart';
import '../../../widgets/omran_back_button.dart';
import '../../../widgets/omran_kit.dart';
import 'chat_view.dart';
import 'chat_widgets.dart';
import '../../../core/theme/theme.dart';
import '../../../widgets/omran_dialogs.dart';
import '../../../widgets/app_refresh.dart';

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

  /// مفتاح الرسالة الواحدة: بيتولد مرة، بيتعاد استخدامه لو الإرسال فشل،
  /// وبيتصفّر بعد النجاح.
  late final _sendKey = PendingSendKey(() => _uuid.v4());
  late final _fileKey = PendingSendKey(() => _uuid.v4());
  static const _uuid = Uuid();

  String get _uid =>
      ref.read(authRepositoryProvider).currentUserId ?? '';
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
    // «بيكتب الآن»: بنتابع الكونتroller نفسه عشان الفيو يفضل زي ما هو.
    _input.addListener(_onTyping);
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
    final api = ref.read(chatRepositoryProvider);
    _msgChannel = api.conversationEventsChannel(
      widget.conversationId,
      onMessagesChanged: () {
        ref.invalidate(_messagesProvider(widget.conversationId));
        ref.invalidate(_conversationProvider(widget.conversationId));
      },
      onConversationChanged: () =>
          ref.invalidate(_conversationProvider(widget.conversationId)),
    );

    // typing via presence — the staff app tracks the same channel name
    _typingChannel = api.typingChannel(widget.conversationId);
    _typingChannel!.onPresenceSync((payload) {
      final typing = _typingChannel!.presenceState().any((state) =>
          state.presences.any((p) =>
              p.payload['typing'] == true && p.payload['uid'] != _uid));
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
    _input.removeListener(_onTyping);
    _msgChannel?.unsubscribe();
    _typingChannel?.unsubscribe();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// presence للموظفين: بيقول إن العميل بيكتب. بيتصفّر بعد ٣ ثواني سكون،
  /// وبيرجع false على طول لو الخانة فضيت.
  void _onTyping() {
    if (_input.text.trim().isEmpty) {
      _typingChannel?.track({'typing': false, 'uid': _uid});
      return;
    }
    _typingChannel?.track({'typing': true, 'uid': _uid});
    _typingDebounce?.cancel();
    _typingDebounce = Timer(const Duration(seconds: 3), () {
      _typingChannel?.track({'typing': false, 'uid': _uid});
    });
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    final clientMsgId = _sendKey.value;
    try {
      await ref.read(chatRepositoryProvider).sendMessage(
            widget.conversationId,
            text,
            clientMsgId: clientMsgId,
          );
      _sendKey.clear();
      _input.clear();
      _typingChannel?.track({'typing': false, 'uid': _uid});
      ref.invalidate(_messagesProvider(widget.conversationId));
      _scrollToEnd();
    } catch (e) {
      logError('chat_screen._send', e);
      if (mounted) {
        showOmranToast(context, 'مش قادرين نبعت الرسالة، جرّب تاني.');
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  /// علامة التسليم من حالة الرسالة الحقيقية، مش من اللي بعت.
  OmranChatDelivery? _deliveryOf(ChatMessage m) {
    if (!m.mine) return null;
    if (m.readAt != null) return OmranChatDelivery.read;
    if (m.deliveredAt != null) return OmranChatDelivery.delivered;
    return OmranChatDelivery.sent;
  }

  String? _timeLabel(String iso) {
    final t = formatTimeAr(iso);
    return t.isEmpty ? null : t;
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

  /// زرار المرفقات الواحد: اختيار صورة أو ملف — الاتنين لسه متاحين.
  Future<void> _attach() async {
    final kind = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.card)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.image_outlined),
              title: const Text('صورة'),
              onTap: () => Navigator.pop(ctx, 'image'),
            ),
            ListTile(
              leading: const Icon(Icons.attach_file),
              title: const Text('ملف'),
              onTap: () => Navigator.pop(ctx, 'file'),
            ),
            const SizedBox(height: AppSpace.x2),
          ],
        ),
      ),
    );
    if (!mounted) return;
    if (kind == 'image') {
      await _pickImage();
    } else if (kind == 'file') {
      await _pickFile();
    }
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
        showOmranToast(context, 'مش قادرين نفتح الصور، جرّب تاني.');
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
        showOmranToast(context, 'مش قادرين نفتح الملفات، جرّب تاني.');
      }
    }
  }

  Future<void> _sendFile(File file, {required String kind}) async {
    setState(() => _sending = true);
    final clientMsgId = _fileKey.value;
    try {
      await ref.read(chatRepositoryProvider).sendAttachment(
            widget.conversationId,
            file,
            kind: kind,
            clientMsgId: clientMsgId,
          );
      _fileKey.clear();
      ref.invalidate(_messagesProvider(widget.conversationId));
      _scrollToEnd();
    } catch (e) {
      logError('chat_screen._sendFile', e);
      if (mounted) {
        showOmranToast(context, 'مش قادرين نرفع الملف، جرّب تاني.');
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
      if (mounted) showOmranToast(context, 'شكراً لتقييمك');
    } catch (e) {
      logError('chat_screen._rate', e);
      if (mounted) showOmranToast(context, 'التقييم اتسجل قبل كده');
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
                loading: () => const AppLoadingBar(),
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
                        padding: const EdgeInsets.all(AppSpace.x6),
                        child: Text(
                          'ابدأ الكلام مع الخبير المسؤول عن طلبك.',
                          textAlign: TextAlign.center,
                          style: AppText.of(context)
                              .body.copyWith(color: AppColors.body)
                              .copyWith(color: AppColors.muted),
                        ),
                      ),
                    );
                  }
                  // فاصل اليوم لكل يوم: أول رسالة في اليوم هي اللي بتحمله.
                  final messages = <OmranChatMessage>[];
                  String? lastDay;
                  for (final m in items) {
                    final day = _dayKey(m.createdAt);
                    final label = day != lastDay ? _dayLabel(m.createdAt) : null;
                    lastDay = day;
                    final path = m.mediaPath;
                    final url = (path == null || path.isEmpty)
                        ? null
                        : ref
                            .watch(chatAttachmentUrlProvider(path))
                            .valueOrNull;
                    messages.add(OmranChatMessage(
                      text: m.body ?? '',
                      mine: m.mine,
                      time: _timeLabel(m.createdAt),
                      dayLabel: label,
                      delivery: _deliveryOf(m),
                      image: (m.kind == 'image' && url != null)
                          ? NetworkImage(url)
                          : null,
                      fileName: m.kind == 'file'
                          ? path?.split('/').last
                          : null,
                    ));
                  }
                  return AppRefresh(
                    onRefresh: () async {
                      final p = _messagesProvider(widget.conversationId);
                      ref.invalidate(p);
                      try {
                        await ref.read(p.future);
                      } catch (_) {
                        // الرسائل القديمة بتفضل معروضة.
                      }
                    },
                    child: ChatView(
                      messages: messages,
                      controller: _input,
                      onSend: _send,
                      onAttach: _attach,
                      typing: _staffTyping,
                      sending: _sending,
                      closedNote: closed
                          ? 'المحادثة مقفولة. لو محتاج حاجة افتح طلب جديد أو كلمنا.'
                          : null,
                    ),
                  );
                },
              ),
            ),
            if (closed && convData?.rating == null) _RatingBar(onRate: _rate),
          ],
        ),
      ),
    );
  }

  /// الرسايل مع فاصل اليوم: String = عنوان اليوم، ChatMessage = رسالة.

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
        AppSpace.x3,
        AppSpace.x2,
        AppSpace.x3,
        AppSpace.x2,
      ),
      child: Row(
        children: [
          const OmranBackButton(),
          Expanded(
            child: Column(
              children: [
                Text(
                  title,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.of(context).sectionTitle.copyWith(color: AppColors.heading),
                ),
                if (parts.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    parts.join(' · '),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.muted),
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
        horizontal: AppSpace.x4,
        vertical: AppSpace.x3,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('المحادثة اتقفلت — قيّم الخدمة', style: AppText.of(context).body.copyWith(color: AppColors.body)),
          const SizedBox(height: AppSpace.x2),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 1; i <= 5; i++)
                IconButton(
                  tooltip: 'تقييم الرد',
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
