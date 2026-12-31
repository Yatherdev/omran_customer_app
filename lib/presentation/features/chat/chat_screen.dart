import 'dart:async';
import '../../../core/app_failure.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../../core/error_log.dart';
import '../../../core/formatters.dart';
import '../../../data/auth_repository.dart';
import '../../../data/chat_repository.dart';
import '../../../data/realtime.dart';
import '../../../data/models.dart';
import '../../../data/ops_config.dart';
import '../../../data/realtime_db_tick.dart';
import '../../../data/request_repository.dart';
import '../../../widgets/app_loading_bar.dart';
import '../../../widgets/app_feedback.dart';
import '../../../widgets/omran_back_button.dart';
import '../../../widgets/omran_kit.dart';
import 'chat_view.dart';
import 'chat_widgets.dart';
import '../../../core/theme/theme.dart';
import '../../../widgets/omran_dialogs.dart';
import '../../../../l10n/app_localizations.dart';
import '../new_request/section_localization.dart';
import '../../../widgets/app_refresh.dart';

part 'chat_providers.dart';
part 'chat_header.dart';

/// حد أول صفحة من الرسايل اللي بتنزل مع فتح المحادثة.
const int _kMessagesPage = 200;

/// حد صفحة «الرسائل الأقدم».
const int _kOlderPage = 50;

/// محادثة الطلب: نص، مؤشر كتابة، وعلامة تسليم.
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
  bool _sending = false;

  /// مفتاح الرسالة الواحدة: بيتولد مرة، بيتعاد استخدامه لو الإرسال فشل،
  /// وبيتصفّر بعد النجاح.
  late final _sendKey = PendingSendKey(() => _uuid.v4());
  static const _uuid = Uuid();

  String get _uid => ref.read(authRepositoryProvider).currentUserId ?? '';
  RealtimeChannel? _msgChannel;
  RealtimeChannel? _typingChannel;
  Timer? _typingDebounce;
  bool _staffTyping = false;

  /// عدد الرسايل اللي اتعلمت مقروء عند آخر نداء.
  int _markedReadCount = -1;

  /// الرسايل الأقدم من أول صفحة (اللي بتنزل مع فتح المحادثة).
  final List<ChatMessage> _older = <ChatMessage>[];
  bool _loadingOlder = false;
  bool _hasOlder = false;

  /// سألنا السيرفر مرة واحدة لكل فتحة، عشان مفيش نداء زيادة في كل بناء.
  bool _askedOlder = false;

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
      await ref
          .read(chatRepositoryProvider)
          .markDelivered(widget.conversationId);
    } catch (e) {
      logError('chat_screen._markDelivered', e);
    }
  }

  /// اللي اتشاف بيتعلّم مقروء: أول تحميل، وأي رسالة جديدة توصل والشاشة مفتوحة.
  /// قبل كده كان بيتنادى من `ref.listen` مرة واحدة، وده مش بيشتغل على أول
  /// قيمة، فمحادثة بتتفتح على رسايل جديدة كانت بتفضل «مقروءتش».
  /// فيه رسايل أقدم؟ أول صفحة أقل من حد الصفحة معناها مفيش أقدم،
  /// فمفيش أي نداء زيادة في المحادثات القصيرة.
  void _checkOlder(List<ChatMessage> items) {
    if (_askedOlder) return;
    _askedOlder = true;
    if (items.length < _kMessagesPage) return;
    unawaited(() async {
      try {
        final more = await ref
            .read(chatRepositoryProvider)
            .hasOlderMessages(widget.conversationId, items.first.createdAt);
        if (!mounted) return;
        setState(() => _hasOlder = more);
      } catch (e) {
        logError('chat_screen.hasOlder', e);
      }
    }());
  }

  /// بيجيب الصفحة اللي قبل أقدم رسالة معروضة ويحطها فوق.
  Future<void> _loadOlder(List<ChatMessage> newest) async {
    if (_loadingOlder) return;
    final oldest = _older.isNotEmpty
        ? _older.first
        : (newest.isNotEmpty ? newest.first : null);
    if (oldest == null) return;
    setState(() => _loadingOlder = true);
    try {
      final page = await ref
          .read(chatRepositoryProvider)
          .fetchMessages(
            widget.conversationId,
            limit: _kOlderPage,
            before: oldest.createdAt,
          );
      if (!mounted) return;
      final known = <String>{
        for (final m in _older) m.id,
        for (final m in newest) m.id,
      };
      final fresh = <ChatMessage>[
        for (final m in page)
          if (!known.contains(m.id)) m,
      ];
      setState(() {
        _older.insertAll(0, fresh);
        _hasOlder = page.length >= _kOlderPage;
        _loadingOlder = false;
      });
    } catch (e) {
      logError('chat_screen.loadOlder', e);
      if (!mounted) return;
      setState(() => _loadingOlder = false);
      showOmranToast(
        context,
        AppLocalizations.of(context).loadMessagesError,
      );
    }
  }

  Future<void> _markReadIfNeeded(List<ChatMessage> items) async {
    final hasUnread = items.any((m) => !m.mine && m.readAt == null);
    if (!hasUnread || _markedReadCount == items.length) return;
    _markedReadCount = items.length;
    try {
      await ref.read(chatRepositoryProvider).markRead(widget.conversationId);
      if (!mounted) return;
      ref.invalidate(messagesProvider(widget.conversationId));
    } catch (e) {
      _markedReadCount = -1;
      logError('chat_screen._markRead', e);
    }
  }

  void _subscribe() {
    final api = ref.read(chatRepositoryProvider);
    _msgChannel = api.conversationEventsChannel(
      widget.conversationId,
      onMessagesChanged: () {
        ref.invalidate(messagesProvider(widget.conversationId));
        ref.invalidate(conversationProvider(widget.conversationId));
      },
      onConversationChanged: () =>
          ref.invalidate(conversationProvider(widget.conversationId)),
    );

    // typing via presence — the staff app tracks the same channel name
    _typingChannel = api.typingChannel(widget.conversationId);
    _typingChannel!.onPresenceSync((payload) {
      final typing = _typingChannel!.presenceState().any(
        (state) => state.presences.any(
          (p) => p.payload['typing'] == true && p.payload['uid'] != _uid,
        ),
      );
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
      _markedReadCount = -1;
      ref.invalidate(messagesProvider(widget.conversationId));
      ref.invalidate(conversationProvider(widget.conversationId));
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _typingDebounce?.cancel();
    _input.removeListener(_onTyping);
    // مش بس unsubscribe: القناة لازم تتشال من العميل كمان، وإلا بتفضل
    // محفوظة عنده وبتتكرر مع كل فتح وقفل للشاشة. بنفضّي المرجع الأول عشان
    // مايتشالش مرتين لو dispose اتنادى تاني.
    final client = ref.read(realtimeClientProvider);
    final msg = _msgChannel;
    _msgChannel = null;
    if (msg != null) client?.removeChannel(msg);
    final typing = _typingChannel;
    _typingChannel = null;
    if (typing != null) client?.removeChannel(typing);
    _input.dispose();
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
      await ref
          .read(chatRepositoryProvider)
          .sendMessage(widget.conversationId, text, clientMsgId: clientMsgId);
      _sendKey.clear();
      _input.clear();
      _typingChannel?.track({'typing': false, 'uid': _uid});
      ref.invalidate(messagesProvider(widget.conversationId));
    } catch (e) {
      logError('chat_screen._send', e);
      if (mounted) {
        showOmranToast(
          context,
          failureFrom(e, operation: 'send_chat_message').message,
        );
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
    final t = AppFormats.of(AppLocalizations.of(context).localeName).time(iso);
    return t.isEmpty ? null : t;
  }

  Future<void> _rate(int stars) async {
    try {
      await ref
          .read(chatRepositoryProvider)
          .rateConversation(widget.conversationId, stars);
      ref.invalidate(conversationProvider(widget.conversationId));
      if (mounted) {
        showOmranToast(context, AppLocalizations.of(context).thanksForRating);
      }
    } catch (e) {
      logError('chat_screen._rate', e);
      if (!mounted) return;
      // «already_rated» غير «مفيش نت» — الرسالة لازم تقول اللي حصل فعلًا.
      final already =
          e is PostgrestException && e.message.contains('already_rated');
      showOmranToast(
        context,
        already
            ? AppLocalizations.of(context).chatRatingAlreadyRecorded
            : AppLocalizations.of(context).chatRatingSaveFailed,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final conv = ref.watch(conversationProvider(widget.conversationId));
    final messages = ref.watch(messagesProvider(widget.conversationId));
    final convData = conv.valueOrNull;
    final closed = convData?.status == 'closed';
    final config = ref.watch(opsConfigProvider).valueOrNull ?? OpsConfig.empty;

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
                    title: l10n.loadMessagesError,
                    onRetry: () => ref.invalidate(
                      messagesProvider(widget.conversationId),
                    ),
                  ),
                ),
                data: (items) {
                  // اللي اتشاف بيتعلّم مقروء بعد ما يتعرض، ومش قبل كده.
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) unawaited(_markReadIfNeeded(items));
                  });
                  _checkOlder(items);
                  if (items.isEmpty && !_staffTyping) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpace.x6),
                        child: Text(
                          convData?.type == 'general'
                              ? AppLocalizations.of(context).chatEmptyGeneral
                              : AppLocalizations.of(context).chatEmptyExpert,
                          textAlign: TextAlign.center,
                          style: AppText.of(context).body
                              .copyWith(color: AppColors.body)
                              .copyWith(color: AppColors.muted),
                        ),
                      ),
                    );
                  }
                  // الأقدم اللي اتحمّل بعدين، وبعده أول صفحة — ومن غير تكرار.
                  final ordered = <ChatMessage>[];
                  final seen = <String>{};
                  for (final m in <ChatMessage>[..._older, ...items]) {
                    if (seen.add(m.id)) ordered.add(m);
                  }
                  // فاصل اليوم لكل يوم: أول رسالة في اليوم هي اللي بتحمله.
                  final messages = <OmranChatMessage>[];
                  String? lastDay;
                  for (final m in ordered) {
                    final day = _dayKey(m.createdAt);
                    final label = day != lastDay
                        ? _dayLabel(context, m.createdAt)
                        : null;
                    lastDay = day;
                    final path = m.mediaPath;
                    final url = (path == null || path.isEmpty)
                        ? null
                        : ref
                              .watch(chatAttachmentUrlProvider(path))
                              .valueOrNull;
                    messages.add(
                      OmranChatMessage(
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
                      ),
                    );
                  }
                  return AppRefresh(
                    onRefresh: () async {
                      final p = messagesProvider(widget.conversationId);
                      ref.invalidate(p);
                      try {
                        await ref.read(p.future);
                      } catch (_) {
                        // الرسائل القديمة بتفضل معروضة.
                      }
                    },
                    child: ChatView(
                      messages: messages,
                      olderCount: _older.length,
                      hasOlder: _hasOlder,
                      loadingOlder: _loadingOlder,
                      onLoadOlder: () => _loadOlder(items),
                      controller: _input,
                      onSend: _send,
                      onAttach: null,
                      typing: _staffTyping,
                      sending: _sending,
                      closedNote: closed ? l10n.closedConversation : null,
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

String _dayLabel(BuildContext context, String iso) {
  final d = DateTime.tryParse(iso)?.toLocal();
  if (d == null) return '';
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(d.year, d.month, d.day);
  final diff = today.difference(day).inDays;
  final l10n = AppLocalizations.of(context);
  if (diff == 0) return l10n.chatToday;
  if (diff == 1) return l10n.chatYesterday;
  return AppFormats.of(l10n.localeName).date(iso);
}
