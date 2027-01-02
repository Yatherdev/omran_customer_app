import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app_icons.dart';
import '../core/offline_status.dart';
import '../data/auth_repository.dart';
import '../core/theme/theme.dart';
import '../l10n/app_localizations.dart';
import 'omran_back_button.dart';

/// هيدر الشاشة: دايرة رجوع، العنوان، سطر الخطوة، وسطر الأوضة لما يكون فيه أوض.
/// الارتفاع ٤٨، و٦٦ لما يبقى فيه سطر أوضة. ممنوع AppBar خام في أي شاشة.
/// الفرق بين مساحة لمس زرار الرجوع والدايرة المرسومة.
const double _backInset = (AppSize.backTap - AppSize.backCircle) / 2;

class AppHeader extends StatelessWidget {
  const AppHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
    this.onBack,
  });

  final String title;

  /// «الخطوة التالتة من خمس · الأسئلة»
  final String? subtitle;

  final String? actionLabel;
  final VoidCallback? onAction;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // ارتفاع أدنى مش ثابت: مع تكبير الخط العنوان بياخد اللي يحتاجه بدل
        // ما يعمل overflow.
        ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSize.header),
      child: Padding(
        // الهامش بيقل بقيمة الفرق بين مساحة اللمس والدايرة، فمكان الدايرة
        // والعنوان على الشاشة زي التصميم بالحرف رغم إن مساحة اللمس أكبر.
        padding: const EdgeInsetsDirectional.only(
          start: AppSpace.screenPadding - _backInset,
          end: AppSpace.screenPadding,
        ),
        // العنوان في منتصف الشاشة فعلًا: الطبقة اللي في النص ليها نفس
        // المسافة على الاتجاهين، فالوسط هو وسط العرض الكامل — مش وسط
        // المساحة اللي بعد زرار الرجوع. الزرار والإجراء فوقها على الجانبين.
        child: SizedBox(
          width: double.infinity,
          child: Stack(
          alignment: AlignmentDirectional.center,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSize.backTap + AppSpace.blockGap - _backInset,
              ),
              child: Center(
                child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: AppText.of(context).cardTitle,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      textAlign: TextAlign.center,
                      style: AppText.of(context)
                          .caption
                          .copyWith(color: AppColors.fieldLabel),
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
              ),
            ),
            Positioned.fill(
              child: Row(
                children: [
                  // الدايرة بتفضل موجودة بعرضها حتى لو مفيش رجوع.
                  if (onBack != null)
                    OmranBackButton(onTap: onBack)
                  else
                    const SizedBox(
                      width: AppSize.backTap,
                      height: AppSize.backTap,
                    ),
                  const Spacer(),
                  if (actionLabel != null)
                    TextButton(
                      onPressed: onAction,
                      child: Text(
                        actionLabel!,
                        style: AppText.of(context)
                            .caption
                            .copyWith(color: AppColors.primary),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
          ),
        ),
        ),
        const _OfflineStrip(),
      ],
    );
  }
}

/// شريط صغير تحت الهيدر: بيظهر بس وهو شايف إن آخر طلب فشل بسبب الشبكة،
/// وبيختفي لوحده أول ما طلب يرجّع رد. مش بياخد مساحة وهو مخفي.
///
/// الشريط نفسه زرار: دوسه بيجرّب طلب صغير، ولو رجع رد بيختفي.
class _OfflineStrip extends ConsumerStatefulWidget {
  const _OfflineStrip();

  @override
  ConsumerState<_OfflineStrip> createState() => _OfflineStripState();
}

class _OfflineStripState extends ConsumerState<_OfflineStrip> {
  bool _busy = false;

  /// محاولة اتصال: أي رد من السيرفر بيطفي العلامة من العميل نفسه، والفشل
  /// بيسيبها شغالة. مفيش رسالة إضافية — الشريط نفسه هو الرسالة.
  Future<void> _retry() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await ref.read(supabaseClientProvider).rpc<dynamic>('get_public_config');
    } catch (_) {
      // لسه مفيش اتصال: العلامة شغالة زي ما هي.
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AnimatedBuilder(
      animation: OfflineStatus.instance,
      builder: (context, _) {
        if (!OfflineStatus.instance.offline) return const SizedBox.shrink();
        return Material(
          color: AppColors.dangerBg,
          child: InkWell(
            onTap: _retry,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: AppSpace.s4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (_busy)
                    const SizedBox(
                      width: 12,
                      height: 12,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation(AppColors.danger),
                      ),
                    )
                  else
                    const AppIcon(OmranIcons.alert, size: AppIconSize.xs, color: AppColors.danger),
                  const SizedBox(width: AppSpace.x2),
                  Text(
                    _busy ? l10n.offlineRetrying : l10n.offlineBanner,
                    textAlign: TextAlign.center,
                    style:
                        AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.danger),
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

/// دايرة ٣٤ بكسل بإطار ١ بكسل، الشكل الوحيد لزر أيقونة في التصميم.
class AppIconButton extends StatelessWidget {
  const AppIconButton({
    super.key,
    required this.paths,
    this.onTap,
    this.label,
  });

  final String paths;
  final VoidCallback? onTap;

  /// الاسم اللي قارئ الشاشة بيقوله. الزر أيقونة بس، فمن غير الاسم ده
  /// قارئ الشاشة بيقول «زر» من غير ما يقول بيعمل إيه.
  final String? label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        // مساحة اللمس ٤٤ والدايرة المرسومة ٣٤ في نصها: الإيد بتلاقي الزر
        // من غير ما شكله يتغيّر.
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: AppSize.backTap,
          height: AppSize.backTap,
          child: Center(
            child: Container(
              width: AppSize.backCircle,
              height: AppSize.backCircle,
              decoration: BoxDecoration(
                color: AppColors.paper,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.inputBorder),
              ),
              child: Center(child: AppIcon(paths, size: AppIconSize.md)),
            ),
          ),
        ),
      ),
    );
  }
}
