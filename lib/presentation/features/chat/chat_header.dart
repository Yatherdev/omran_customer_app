part of 'chat_screen.dart';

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
    final l10n = AppLocalizations.of(context);
    final categoryAr = (req?['categories'] as Map?)?['name_ar'] as String?;
    final title = conversation?.type == 'general'
        ? l10n.chatGeneralTitle
        : (categoryAr == null || categoryAr.trim().isEmpty
            ? l10n.chatOrderTitle
            : (AppFormats.of(l10n.localeName).isArabic
                ? categoryAr
                : englishLabel(categoryAr)));
    final orderNo = (req?['order_number'] as String?)?.trim() ?? '';

    final parts = <String>[
      if (orderNo.isNotEmpty) l10n.chatOrderLine(ltrIsolate(orderNo)),
      if (expert != null) l10n.chatExpertLine(expert),
    ];

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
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
                  style: AppText.of(
                    context,
                  ).sectionTitle.copyWith(color: AppColors.heading),
                ),
                if (parts.isNotEmpty) ...[
                  const SizedBox(height: AppSpace.s2),
                  Text(
                    parts.join(' · '),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.of(context).caption
                        .copyWith(color: AppColors.muted)
                        .copyWith(color: AppColors.muted),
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
              title: Text(AppLocalizations.of(context).chatRefresh),
              onTap: () {
                Navigator.pop(ctx);
                ref.invalidate(messagesProvider(conversation?.id ?? ''));
                ref.invalidate(conversationProvider(conversation?.id ?? ''));
              },
            ),
            ListTile(
              leading: const Icon(
                Icons.report_gmailerrorred_outlined,
                color: AppColors.textBrown,
              ),
              title: Text(AppLocalizations.of(context).chatReportProblem),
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
          child: Icon(icon, size: AppIconSize.lg, color: AppColors.heading),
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
          Text(
            AppLocalizations.of(context).chatClosedRate,
            style: AppText.of(context).body.copyWith(color: AppColors.body),
          ),
          const SizedBox(height: AppSpace.x2),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 1; i <= 5; i++)
                IconButton(
                  tooltip: AppLocalizations.of(context).chatRateReply,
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
