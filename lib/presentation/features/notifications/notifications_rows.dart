part of 'notifications_screen.dart';

class _Item {
  const _Item.header(this.label) : row = null;
  const _Item.row(this.row) : label = null;

  final String? label;
  final Map<String, dynamic>? row;
}

class _DayHeader extends StatelessWidget {
  const _DayHeader({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpace.s4,
        AppSpace.s12,
        AppSpace.s4,
        AppSpace.s8,
      ),
      child: Text(
        label,
        style: AppText.of(
          context,
        ).caption.copyWith(color: AppColors.muted, fontWeight: FontWeight.w600),
      ),
    );
  }
}

String _notificationTitle(
  AppLocalizations l10n,
  Map<String, dynamic> payload,
  String type,
  bool isArabic,
) {
  final serverTitle = (payload[isArabic ? 'title_ar' : 'title_en'] as String?)
      ?.trim();
  if (serverTitle != null && serverTitle.isNotEmpty) return serverTitle;
  if (type == 'chat_reply') return l10n.notificationChatReplyTitle;
  if (type == 'refund_recorded') return l10n.notificationRefundTitle;
  if (type.startsWith('payment')) return l10n.notificationPaymentTitle;
  if (type == 'quote_final') return l10n.notificationFinalQuoteTitle;
  if (type.startsWith('quote')) return l10n.notificationQuoteTitle;
  if (type == 'measurements_saved' || type.startsWith('inspection')) {
    return l10n.notificationInspectionTitle;
  }
  if (type == 'warranty_added') return l10n.notificationWarrantyTitle;
  if (type.startsWith('booking')) return l10n.notificationBookingTitle;
  if (type == 'expert_assigned') return l10n.notificationExpertTitle;
  if (type == 'complaint_update') return l10n.notificationComplaintTitle;
  if (type == 'delivery_recorded') return l10n.notificationDeliveryTitle;
  if (type.startsWith('contract')) return l10n.notificationContractTitle;
  if (type.startsWith('stage') || type.startsWith('request_')) {
    return l10n.notificationRequestTitle;
  }
  return l10n.notificationGenericTitle;
}

/// صف إشعار: أيقونة النوع على اليمين، العنوان والسطر الثانوي، والوقت على
/// الشمال، ونقطة صغيرة لو لسه مقروءش.
class _NotificationRow extends StatelessWidget {
  const _NotificationRow({required this.n, required this.onTap});

  final Map<String, dynamic> n;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final l10n = AppLocalizations.of(context);
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final payload =
        (n['payload'] as Map?)?.cast<String, dynamic>() ??
        const <String, dynamic>{};
    final type = n['type'] as String? ?? '';
    final look = _lookFor(type);
    final isNew = n['read_at'] == null;
    final body =
        (payload[isArabic ? 'body_ar' : 'body_en'] as String?)?.trim() ?? '';
    final title = _notificationTitle(l10n, payload, type, isArabic);
    final since = _whenLabel(context, n['created_at'] as String?);

    return LayoutBuilder(
      builder: (context, constraints) {
        // على ٣٢٠ بنصغّر الأيقونة والحواف شوية عشان العنوان ياخد مساحته.
        final narrow = constraints.maxWidth < 360;
        final iconBox = narrow ? 36.0 : AppSize.glassIconSquare;
        return Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppRadius.card),
            child: AppCard(
              padding: narrow
                  ? const EdgeInsets.symmetric(horizontal: AppSpace.s12, vertical: AppSpace.s10)
                  : const EdgeInsets.symmetric(horizontal: AppSpace.s14, vertical: AppSpace.s12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // أيقونة النوع في مربع بلمسة لون خفيفة.
                  Container(
                    width: iconBox,
                    height: iconBox,
                    decoration: BoxDecoration(
                      color: look.tint.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(AppRadius.tile),
                    ),
                    child: Icon(
                      look.icon,
                      size: narrow ? AppIconSize.base : AppIconSize.lg,
                      color: look.tint,
                    ),
                  ),
                  SizedBox(width: narrow ? AppSpace.s8 : AppSpace.s12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              // العنوان بيلفّ على سطرين ومابيتقصّش أبدًا.
                              child: Text(
                                title,
                                softWrap: true,
                                // كل سطر ملزوق في حافة العمود اليمين، زي باقي
                                // صفوف التطبيق — مش في النص.
                                textAlign: TextAlign.start,
                                style: text.cardTitle.copyWith(
                                  color: AppColors.heading,
                                ),
                              ),
                            ),
                            if (since.isNotEmpty) ...[
                              const SizedBox(width: AppSpace.s8),
                              Text(
                                since,
                                textAlign: TextAlign.start,
                                style: text.caption.copyWith(
                                  color: AppColors.muted,
                                ),
                              ),
                            ],
                            if (isNew) ...[
                              const SizedBox(width: AppSpace.s6),
                              Container(
                                margin: const EdgeInsets.only(top: AppSpace.s6),
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ],
                        ),
                        if (body.isNotEmpty) ...[
                          const SizedBox(height: AppSpace.s4),
                          Text(
                            body,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.start,
                            style: text.caption.copyWith(color: AppColors.ink2),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
