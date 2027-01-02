import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../data/chat_repository.dart';
import '../../../data/realtime_db_tick.dart';
import '../../../widgets/app_icons.dart';
import '../../../widgets/app_sections.dart';
import '../../navigation/app_nav.dart';
import '../../../widgets/app_loading_bar.dart';
import '../../../widgets/app_bell_button.dart';
import '../../../widgets/omran_surfaces.dart';
import '../../../widgets/app_feedback.dart';
import '../../../widgets/live_refresh.dart';
import '../requests/requests_screen.dart' show requestStatusLabelL10n;
import '../../../core/theme/theme.dart';
import '../../../widgets/app_refresh.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../core/ui_copy.dart';

/// محادثة واحدة لكل طلب — مش لكل شخص.
final orderThreadsProvider = FutureProvider.autoDispose<List<OrderThread>>((
  ref,
) {
    ref.watch(realtimeTickProvider(DbTickKind.chat));
  ref.watch(realtimeTickProvider(DbTickKind.orders));
  return ref.watch(chatRepositoryProvider).fetchOrderThreads();
});

/// تاب المحادثات: مش قايمة شات، سؤال «استفسارك بخصوص إيه؟» وبعده طلبات
/// العميل. اختيار طلب بيفتح محادثته هو، والخبير المسؤول عنه هو اللي بيرد.
class ConversationsScreen extends ConsumerWidget {
  const ConversationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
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
            loading: () => const AppLoadingBar(),
            error: (_, __) => Center(
              child: AppErrorState(
                title: l10n.conversationLoadError,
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
    final l10n = AppLocalizations.of(context);
    return AppRefresh(
      onRefresh: () =>
          refreshAll(ref, <ProviderOrFamily>[orderThreadsProvider]),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsetsDirectional.fromSTEB(
          AppSpace.screenPadding,
          AppSpace.x2,
          AppSpace.screenPadding,
          AppSpace.x6,
        ),
        children: [
          // الهيدر: العنوان على اليمين (بداية السطر في RTL) والجرس على الشمال.
          // أول ابن في Row في RTL بيقعد على اليمين، فالعمود الأول والعنوان
          // جواه بيبدأ من اليمين، والجرس آخر ابن = الشمال.
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.conversations,
                      style: AppText.of(
                        context,
                      ).pageTitle.copyWith(color: AppColors.heading),
                    ),
                    const SizedBox(height: AppSpace.s2),
                    Text(
                      l10n.conversationsSubtitle,
                      style: AppText.of(context).caption
                          .copyWith(color: AppColors.muted)
                          .copyWith(color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.x3),
              const AppBellButton(),
            ],
          ),
          const SizedBox(height: AppSpace.x4),

          // محادثة من غير طلب: سؤال عن الأسعار أو الخامات قبل ما يبعت طلب.
          const GeneralChatCard(),
          const SizedBox(height: AppSpace.x5),

          Text(
            l10n.conversationQuestion,
            textAlign: TextAlign.center,
            style: AppText.of(
              context,
            ).pageTitle.copyWith(color: AppColors.heading),
          ),
          const SizedBox(height: AppSpace.x2),
          Text(
            l10n.conversationChooseRequest,
            textAlign: TextAlign.center,
            style: AppText.of(context).body
                .copyWith(color: AppColors.body)
                .copyWith(color: AppColors.muted),
          ),
          const SizedBox(height: AppSpace.x5),

          if (threads.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpace.x6),
              child: Text(
                l10n.noRequestsChats,
                textAlign: TextAlign.center,
                style: AppText.of(context).body
                    .copyWith(color: AppColors.body)
                    .copyWith(color: AppColors.muted),
              ),
            )
          else ...[
            ThreadSectionLabel(l10n.yourRequests),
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

/// وسم القسم: شرطة برتقالية، الكلمة، وخط رفيع بيكمّل السطر (اتجاه «طبقات»).
class ThreadSectionLabel extends StatelessWidget {
  const ThreadSectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s2),
      child: OmranSectionRule(text),
    );
  }
}

/// صف طلب على اتجاه «طبقات»: كارت أبيض بظل خفيف، مربع أيقونة القسم،
/// اسم الطلب، «طلب WD-1042» + شريحة الحالة، وسهم.
class OrderThreadRow extends ConsumerWidget {
  const OrderThreadRow({super.key, required this.thread});

  final OrderThread thread;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = _threadStatusLabel(
      AppLocalizations.of(context),
      thread.requestStatus,
    );
    final tone = _statusTone(thread.requestStatus);
    final icon = _sectionIcon(thread.title);

    return OmranSurface(
      padding: const EdgeInsets.all(AppSpace.x3),
      onTap: () => openRequestChat(
        context,
        ref,
        thread.requestId,
        screen: 'conversations_screen',
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: AppColors.inputFill,
              borderRadius: BorderRadius.circular(AppRadius.control),
              border: Border.all(color: AppColors.iconSquareBorder),
            ),
            child: Center(
              child: AppIcon(icon, size: AppIconSize.xl, color: AppColors.textBrown),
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
                  style: AppText.of(
                    context,
                  ).sectionTitle.copyWith(color: AppColors.heading),
                ),
                const SizedBox(height: AppSpace.s3),
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        thread.orderNumber.isEmpty
                            ? uiCopy(
                                AppLocalizations.of(context),
                                ar: 'طلب',
                                en: 'Request',
                              )
                            : uiCopy(
                                AppLocalizations.of(context),
                                ar: 'طلب ${ltrIsolate(thread.orderNumber)}',
                                en: 'Request ${ltrIsolate(thread.orderNumber)}',
                              ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.of(
                          context,
                        ).caption.copyWith(color: AppColors.muted),
                      ),
                    ),
                    const SizedBox(width: AppSpace.s6),
                    OmranStatusPill(label: status, tone: tone),
                  ],
                ),
                if ((thread.expertName ?? '').trim().isNotEmpty) ...[
                  const SizedBox(height: AppSpace.s2),
                  Text(
                    uiCopy(
                      AppLocalizations.of(context),
                      ar: 'الخبير ${thread.expertName!.trim()}',
                      en: 'Expert ${thread.expertName!.trim()}',
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.of(
                      context,
                    ).caption.copyWith(color: AppColors.muted),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpace.x2),
          const Icon(Icons.chevron_right, size: AppIconSize.lg, color: AppColors.oak400),
        ],
      ),
    );
  }
}

/// «قيد التنفيذ» في المحادثات، وباقي الحالات بنفس كلام «طلباتي».
String _threadStatusLabel(AppLocalizations l10n, String status) =>
    switch (status) {
      'in_production' => l10n.inProgress,
      _ => requestStatusLabelL10n(l10n, status),
    };

OmranPillTone _statusTone(String status) => switch (status) {
  'awaiting_customer' => OmranPillTone.warm,
  'delivered' || 'closed' => OmranPillTone.success,
  'cancelled' => OmranPillTone.danger,
  'quoted' || 'negotiating' || 'contracted' => OmranPillTone.warm,
  _ => OmranPillTone.quiet,
};

/// أيقونة القسم اللي الطلب تابع له، ومن غير مطابقة أيقونة البيت.
String _sectionIcon(String title) {
  for (final s in omranSections) {
    if (s.title == title) return s.icon;
  }
  return OmranIcons.house;
}

/// كارت «كلمنا من غير طلب»: كارت كريمي بحد دافي بيميّزه عن كروت الطلبات،
/// مربع أيقونة أبيض، والكلام، وسهم — بيفتح محادثة عامة مع الفريق.
class GeneralChatCard extends ConsumerWidget {
  const GeneralChatCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return OmranSurface(
      fillColor: AppColors.accentSoft,
      borderColor: AppColors.warmBorder,
      onTap: () =>
          openGeneralChat(context, ref, screen: 'conversations_screen'),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: AppColors.paper,
              borderRadius: BorderRadius.circular(AppRadius.control),
              border: Border.all(color: AppColors.warmBorder),
            ),
            child: const Center(
              child: Icon(
                Icons.chat_bubble_outline,
                size: AppIconSize.lg,
                color: AppColors.brandOrange,
              ),
            ),
          ),
          const SizedBox(width: AppSpace.x3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.generalChatTitle,
                  style: AppText.of(context).body
                      .copyWith(color: AppColors.body)
                      .copyWith(color: AppColors.heading),
                ),
                const SizedBox(height: AppSpace.s2),
                Text(
                  l10n.generalChatSubtitle,
                  style: AppText.of(
                    context,
                  ).caption.copyWith(color: AppColors.muted),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.chevron_left,
            size: AppIconSize.lg,
            color: AppColors.quieterText,
          ),
        ],
      ),
    );
  }
}
