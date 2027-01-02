part of 'quote_view_screen.dart';

/// الورقة A4 مصغّرة على عرض الموبايل — نفس الودجت ونفس البكسلات.
/// الورقة نفسها: عرضها ثابت بتصميمها، وفي المنتصف بالظبط.
///
/// قبل كده الورقة كانت بتترسم بعرض التصميم (٣٥٨) وبتقعد على أول المساحة،
/// فكان بيطلع فراغ من ناحية ومفيش من الناحية التانية — والورقة مش في النص.
/// دلوقتي بتتوسّط، وبتصغّر لو الشاشة أضيق من عرضها.
Widget _sheetBox(QuoteDocumentData doc, double maxWidth) {
  const designWidth = kQuoteDocDesignWidth;
  final width = maxWidth < designWidth ? maxWidth : designWidth;
  return Center(
    child: SizedBox(
      width: width,
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.sheetBorder),
        ),
        child: FittedBox(
          fit: BoxFit.fitWidth,
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: designWidth,
            child: QuoteDocument(data: doc),
          ),
        ),
      ),
    ),
  );
}

/// صفحة عرض واحدة جوّه السحب: الورقة، وشريحة صغيرة فوق حدها العلوي
/// برقم العرض لما يبقى فيه أكتر من عرض.
class _QuotePage extends ConsumerWidget {
  const _QuotePage({
    required this.versionId,
    required this.number,
    required this.total,
  });

  final String versionId;
  final int number;
  final int total;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(quoteViewProvider(versionId));
    return async.when(
      loading: () => const AppLoadingBar(),
      error: (e, _) => QuoteErrorView(
        onRetry: () => ref.invalidate(quoteViewProvider(versionId)),
      ),
      data: (data) {
        final multi = total > 1;
        return LayoutBuilder(
          builder: (ctx, c) => AppRefresh(
            // السحب من أول المحتوى بيحدّث العرض من غير ما يقفل الشيت.
            onRefresh: () => refreshAll(ref, <ProviderOrFamily>[
              quoteViewProvider(versionId),
            ]),
            child: SingleChildScrollView(
            // تحت: مسافة على أرضية الصفحة عشان ختم الشركة والتوقيع يبانوا
            // كاملين لما العميل يوصل لآخر الورقة، والنقط تفضل بره الورقة.
            // مسافة واحدة على الاتجاهين، وفوق زي تحت (٢٢ فوق في حالة
            // العروض المتعددة عشان شريحة الرقم اللي نصها فوق الحد).
            padding: EdgeInsets.symmetric(
              horizontal: AppSpace.s12,
              vertical: multi ? 22 : AppSpace.s12,
            ),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                _sheetBox(data.doc, c.maxWidth - 24),
                // الشريحة ملزوقة في حد الورقة من فوق، نصها فوق الحد ونصها
                // جوّه — مش سطر في الصفحة.
                if (multi)
                  Positioned(
                    top: -11,
                    left: 0,
                    right: 0,
                    child: Center(child: _offerChip(context, number)),
                  ),
              ],
            ),
            ),
          ),
        );
      },
    );
  }

  Widget _offerChip(BuildContext context, int number) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s10, vertical: AppSpace.s2),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.sheetBorder),
      ),
      child: Text(
        AppLocalizations.of(context).quoteSheetTitle(
          AppFormats.of(AppLocalizations.of(context).localeName).digits(number),
        ),
        style: AppText.of(context).caption.copyWith(color: AppColors.heading),
      ),
    );
  }
}

// small local button

class _Button extends StatelessWidget {
  const _Button({
    required this.label,
    required this.filled,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool filled;
  final VoidCallback? onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final bg = filled
        ? (enabled ? AppColors.primary : AppColors.cardTop)
        : (enabled ? AppColors.surface : AppColors.cardTop);
    final fg = filled
        ? (enabled ? AppColors.onDarkSoft : AppColors.quieterText)
        : (enabled ? AppColors.heading : AppColors.quieterText);
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(AppRadius.iconSquare),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.iconSquare),
        child: Container(
          height: 46,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.iconSquare),
            border: filled ? null : Border.all(color: AppColors.quietLine),
          ),
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: AppIconSize.md, color: fg),
                const SizedBox(width: AppSpace.s5),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.of(context).caption.copyWith(color: fg),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
