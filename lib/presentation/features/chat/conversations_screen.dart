import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/chat_repository.dart';
import '../../../data/models.dart';
import '../../../data/request_repository.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/common.dart';
import '../../widgets/feedback.dart';
import '../../widgets/live_refresh.dart';
import '../../../data/realtime_db_tick.dart';

final _conversationsProvider = FutureProvider((ref) async {
      ref.watch(realtimeDbTickProvider); // realtime refresh
  return ref.watch(chatRepositoryProvider).fetchConversations();
});

/// Conversations list for the chat tab. Each row opens C10.
class ConversationsScreen extends ConsumerWidget {
  const ConversationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final convs = ref.watch(_conversationsProvider);

    return LiveRefresh(
      specs: const [
        ('conversations', null, null),
        ('messages', null, null),
      ],
      onEvent: () => ref.invalidate(_conversationsProvider),
      child: Scaffold(
      appBar: AppBar(title: const Text('المحادثات')),
      body: convs.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => AppErrorState(
          title: 'مش قادرين نحمّل المحادثات',
          onRetry: () => ref.invalidate(_conversationsProvider),
        ),
        data: (items) {
          if (items.isEmpty) {
            return const AppEmptyState(
              title: 'مفيش محادثات لسه',
              message: 'لما تبعت طلب أو يرد عليك الخبير هتظهر هنا',
            );
          }
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(_conversationsProvider),
            child: ListView.separated(
              padding: const EdgeInsets.all(AppSpacing.screenPadding),
              itemCount: items.length,
              separatorBuilder: (_, __) =>
                  const SizedBox(height: AppSpacing.x2),
              itemBuilder: (_, i) => _ConversationTile(
                conversation: items[i],
                requestId: items[i].requestId,
              ),
            ),
          );
        },
      ),
      ),
    );
  }
}

class _ConversationTile extends ConsumerWidget {
  const _ConversationTile({required this.conversation, this.requestId});

  final Conversation conversation;
  final String? requestId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoryName = requestId == null
        ? null
        : ref
            .watch(_categoryProvider(requestId!))
            .valueOrNull;

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.x3),
      onTap: () => context.push('/chat/${conversation.id}'),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: AppColors.oak200,
            child: const Icon(Icons.chat_bubble_outline,
                color: AppColors.textBrown),
          ),
          const SizedBox(width: AppSpacing.x3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  categoryName ?? 'محادثة',
                  style: AppText.bodyMedium,
                ),
                const SizedBox(height: 2),
                Text(
                  conversation.lastMessage ?? 'ابدأ المحادثة',
                  style: AppText.caption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (conversation.status == 'waiting_customer')
            Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                color: AppColors.clay700,
                shape: BoxShape.circle,
              ),
            ),
        ],
      ),
    );
  }
}

final _categoryProvider = FutureProvider.family<String?, String>(
  (ref, requestId) async {
    final r = await ref
        .watch(requestRepositoryProvider)
        .fetchRequest(requestId);
    return (r?['categories'] as Map?)?['name_ar'] as String?;
  },
);
