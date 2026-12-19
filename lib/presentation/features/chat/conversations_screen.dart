import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../data/chat_repository.dart';
import '../../../data/realtime_db_tick.dart';
import '../../../core/kit/app_icons.dart';
import '../../../core/kit/app_sections.dart';
import '../../navigation/app_nav.dart';
import '../../../widgets/app_bell_button.dart';
import '../../../widgets/feedback.dart';
import '../../../widgets/live_refresh.dart';
import '../requests/requests_screen.dart' show requestStatusLabel;
import '../../../core/theme/theme.dart';

/// محادثة واحدة لكل طلب — مش لكل شخص.
final orderThreadsProvider = FutureProvider<List<OrderThread>>((ref) {
  ref.watch(realtimeDbTickProvider);
  return ref.watch(chatRepositoryProvider).fetchOrderThreads();
});

/// تاب المحادثات: مش قايمة شات، سؤال «استفسارك بخصوص إيه؟» وبعده طلبات
/// العميل. اختيار طلب بيفتح محادثته هو، والخبير المسؤول عنه هو اللي بيرد.
class ConversationsScreen extends ConsumerWidget {
  const ConversationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final threads = ref.watch(orderThreadsProvider);

    return Scaffold(
      backgroundColor: AppColors.page,
      body: SafeArea(
        child: LiveRefresh(
          specs: const [
            ('requests', null, null),
            ('conversations', null, null),
            ('messages', null, null),
          ],
          onEvent: () => ref.invalidate(orderThreadsProvider),
          child: threads.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, __) => Center(
              child: AppErrorState(
                title: 'مش قادرين نحمّل طلباتك',
                onRetry: () => ref.invalidate(orderThreadsProvider),
              ),
            ),
            data: (items) => ConversationsBody(threads: items),
          ),
        ),
      ),
    );
  }
}

class ConversationsBody extends ConsumerWidget {
  const ConversationsBody({super.key, required this.threads});

  final List<OrderThread> threads;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return RefreshIndicator(
      color: AppColors.primary,
      backgroundColor: AppColors.surface,
      onRefresh: () async {
        ref.invalidate(orderThreadsProvider);
        await ref.read(orderThreadsProvider.future);
      },
      child: ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppSpace.screenPadding,
        AppSpace.x2,
        AppSpace.screenPadding,
        AppSpace.x6,
      ),
      children: [
        // الهيدر: الجرس على الشمال، والعنوان على اليمين.
        Row(
          children: [
            const AppBellButton(),
            const SizedBox(width: AppSpace.x3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('المحادثات', style: AppText.of(context).title),
                  const SizedBox(height: 2),
                  Text(
                    'كل طلب له محادثة لوحده',
                    style: AppText.of(context).caption.copyWith(color: AppColors.muted),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.x4),

        // محادثة من غير طلب: سؤال عن الأسعار أو الخامات قبل ما يبعت طلب.
        const GeneralChatCard(),
        const SizedBox(height: AppSpace.x5),

        Text(
          'استفسارك بخصوص إيه؟',
          textAlign: TextAlign.center,
          style: AppText.of(context).display.copyWith(fontSize: context.sizes.f(23), height: 1.35),
        ),
        const SizedBox(height: AppSpace.x2),
        Text(
          'اختار الطلب اللي عايز تتكلم عنه، وهتفتح محادثة مع الخبير المسؤول عنه.',
          textAlign: TextAlign.center,
          style: AppText.of(context).body.copyWith(color: AppColors.muted, height: 1.6),
        ),
        const SizedBox(height: AppSpace.x5),

        if (threads.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.x6),
            child: Text(
              'لسه مفيش طلبات. أول ما تبعت طلب، هتفتح محادثة مع الخبير المسؤول عنه.',
              textAlign: TextAlign.center,
              style: AppText.of(context).body.copyWith(color: AppColors.muted),
            ),
          )
        else ...[
          const ThreadSectionLabel('طلباتك'),
          const SizedBox(height: AppSpace.x2),
          for (final t in threads) ...[
            OrderThreadRow(thread: t),
            const SizedBox(height: AppSpace.x2 + 2),
          ],
        ],
      ],
      ),
    );
  }
}

/// وسم القسم: كلمة على اليمين وجنبها شرطة برتقالية قصيرة.
class ThreadSectionLabel extends StatelessWidget {
  const ThreadSectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Container(
          width: 3,
          height: 14,
          decoration: BoxDecoration(
            color: AppColors.brandOrange,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: AppSpace.x1 + 2),
        Text(
          text,
          style: AppText.of(context).bodyMedium.copyWith(
            color: AppColors.labelSection,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

/// صف طلب: أيقونة القسم، اسم الطلب، «طلب WD-1042 · الحالة»، وسهم.
class OrderThreadRow extends ConsumerWidget {
  const OrderThreadRow({super.key, required this.thread});

  final OrderThread thread;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = _threadStatusLabel(thread.requestStatus);
    final statusColor = _statusColor(thread.requestStatus);
    final icon = _sectionIcon(thread.title);

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => openRequestChat(
          context,
          ref,
          thread.requestId,
          screen: 'conversations_screen',
        ),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.hairline),
          ),
          padding: const EdgeInsets.all(AppSpace.x3),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: AppColors.inputFill,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.iconSquareBorder),
                ),
                child: Center(
                  child: AppIcon(icon, size: 22, color: AppColors.textBrown),
                ),
              ),
              const SizedBox(width: AppSpace.x3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      thread.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.of(context).section,
                    ),
                    const SizedBox(height: 2),
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: thread.orderNumber.isEmpty
                                ? 'طلب'
                                : 'طلب ${ltrIsolate(thread.orderNumber)} · ',
                            style: AppText.of(context).caption.copyWith(
                              color: AppColors.muted,
                            ),
                          ),
                          TextSpan(
                            text: status,
                            style: AppText.of(context).caption.copyWith(
                              color: statusColor,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if ((thread.expertName ?? '').trim().isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        'الخبير ${thread.expertName!.trim()}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.of(context).caption.copyWith(
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.x2),
              const Icon(
                Icons.chevron_right,
                size: 20,
                color: AppColors.oak400,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// «قيد التنفيذ» في المحادثات، وباقي الحالات بنفس كلام «طلباتي».
String _threadStatusLabel(String status) => switch (status) {
      'in_production' => 'قيد التنفيذ',
      _ => requestStatusLabel(status),
    };

Color _statusColor(String status) => switch (status) {
      'awaiting_customer' => AppColors.brandOrange,
      'delivered' || 'closed' => AppColors.success,
      'cancelled' => AppColors.error,
      'quoted' || 'negotiating' || 'contracted' => AppColors.accent,
      _ => AppColors.muted,
    };

/// أيقونة القسم اللي الطلب تابع له، ومن غير مطابقة أيقونة البيت.
String _sectionIcon(String title) {
  for (final s in omranSections) {
    if (s.title == title) return s.icon;
  }
  return OmranIcons.house;
}

/// كارت «كلمنا من غير طلب» في أول تاب الرسائل: بيفتح محادثة عامة مع الفريق،
/// من غير ما يبقى وراها طلب.
class GeneralChatCard extends ConsumerWidget {
  const GeneralChatCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => openGeneralChat(
          context,
          ref,
          screen: 'conversations_screen',
        ),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.hairline),
          ),
          padding: const EdgeInsets.all(AppSpace.x3),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: AppColors.inputFill,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.iconSquareBorder),
                ),
                child: const Center(
                  child: Icon(
                    Icons.chat_bubble_outline,
                    size: 20,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(width: AppSpace.x3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'كلمنا من غير طلب',
                      style: AppText.of(context).bodyMedium.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.heading,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'سؤال عن الأسعار أو الخامات',
                      style: AppText.of(context)
                          .caption
                          .copyWith(color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_left,
                size: 20,
                color: AppColors.quieterText,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
