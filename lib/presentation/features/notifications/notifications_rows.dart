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
        style: AppText.of(context).caption.copyWith(
              color: AppColors.muted,
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }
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
    final payload = (n['payload'] as Map?) ?? const {};
    final type = n['type'] as String? ?? '';
    final look = _lookFor(type);
    final isNew = n['read_at'] == null;
    final body = (payload['body_ar'] as String?)?.trim() ?? '';
    final title = (payload['title_ar'] as String?)?.trim();
    final since = _whenLabel(n['created_at'] as String?);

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
              ? const EdgeInsets.symmetric(horizontal: 12, vertical: 10)
              : const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
                            (title == null || title.isEmpty)
                                ? 'تحديث على طلبك'
                                : title,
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
                            margin: const EdgeInsets.only(top: 6),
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
