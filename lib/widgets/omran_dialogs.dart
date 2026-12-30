import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';

import 'app_icons.dart';
import '../core/theme/theme.dart';

/// عيلة عمران للدايلوجات والرسايل — ملف واحد، مفيش AlertDialog خام جواه.
///
/// أربع نغمات (تأكيد / خطر / نجاح / خطأ) + سنّاكبار + بانر.
/// كل لون من [AppColors]، وكل مسافة من [AppSpace]، وكل نص من [AppText]/[AppType].
/// الشكل: سطح #FCFBF9، حد [AppColors.inputBorder]، راديوس 22، مربع أيقونة 44/14،
/// وزرارين فوق بعض (أساسي 46/14 وتحته إلغاء بحد 1.5).
enum OmranDialogTone { confirm, danger, success, error }

/// نغمة البانر.
enum OmranBannerTone { info, warning, danger, success }

// ---------------------------------------------------------------- tone tables

class _ToneColors {
  const _ToneColors({
    required this.ink,
    required this.tint,
    required this.border,
    required this.action,
  });

  /// لون الأيقونة والنص المميز.
  final Color ink;

  /// خلفية مربع الأيقونة والكالات.
  final Color tint;
  final Color border;

  /// لون الزرار الأساسي.
  final Color action;

  static _ToneColors of(OmranDialogTone tone) {
    switch (tone) {
      case OmranDialogTone.danger:
        return const _ToneColors(
          ink: AppColors.danger,
          tint: AppColors.dangerBg,
          border: AppColors.dangerBorder,
          action: AppColors.error,
        );
      case OmranDialogTone.success:
        return const _ToneColors(
          ink: AppColors.success,
          tint: AppColors.successBg,
          border: AppColors.successBorder,
          action: AppColors.primary,
        );
      case OmranDialogTone.error:
        return const _ToneColors(
          ink: AppColors.error,
          tint: AppColors.errorTint,
          border: AppColors.errorBorder,
          action: AppColors.primary,
        );
      case OmranDialogTone.confirm:
        return const _ToneColors(
          ink: AppColors.primary,
          tint: AppColors.accentSoft,
          border: AppColors.hairline,
          action: AppColors.primary,
        );
    }
  }

  static IconData iconOf(OmranDialogTone tone) {
    switch (tone) {
      case OmranDialogTone.danger:
        return Icons.delete_outline_rounded;
      case OmranDialogTone.success:
        return Icons.check_rounded;
      case OmranDialogTone.error:
        return Icons.error_outline_rounded;
      case OmranDialogTone.confirm:
        return Icons.help_outline_rounded;
    }
  }
}

// ------------------------------------------------------------------ the shell

/// جسم الدايلوج. بتستعمله الدوال الجاهزة تحت، أو تناديه مباشرة لو محتاج
/// محتوى خاص (حقل كتابة، صورة، قايمة).
class OmranDialog extends StatelessWidget {
  const OmranDialog({
    super.key,
    required this.title,
    required this.tone,
    this.message,
    this.note,
    this.noteWidget,
    this.icon,
    this.header,
    this.child,
    this.primaryLabel,
    this.onPrimary,
    this.primaryBusy = false,
    this.secondaryLabel,
    this.onSecondary,
  });

  final String title;
  final OmranDialogTone tone;
  final String? message;

  /// سطر تحذيري جوه كالات ملوّن (اختياري). بياخد لون النغمة.
  final String? note;

  /// بديل [note] لما السطر نفسه يحتاج جزء يتضغط (زي لينك). بيترسم في نفس
  /// الكالات الملوّن بدل النص العادي.
  final Widget? noteWidget;
  final IconData? icon;

  /// رأس مخصّص بدل مربع الأيقونة (زي اللوجو في دايلوج «الجديد»). لو موجود
  /// بياخد مكان المربع، ونفس شكل الدايلوج باقي زي ما هو.
  final Widget? header;

  /// محتوى إضافي بين الشرح والزرارين.
  final Widget? child;
  final String? primaryLabel;
  final VoidCallback? onPrimary;
  final bool primaryBusy;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) {
    final t = _ToneColors.of(tone);
    final text = AppText.of(context);
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: AppSpace.s24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Container(
          padding: const EdgeInsets.all(AppSpace.s18),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppColors.inputBorder),
            boxShadow: AppShadow.cardRaised,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // النص الطويل (زي شروط العقد) بيسكرول جوه الدايلوج، والزرار
              // بيفضل ظاهر — مفيش overflow مهما كان طول النص أو مقاس الخط.
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
              if (header != null)
                header!
              else
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: t.tint,
                    borderRadius: BorderRadius.circular(AppRadius.control),
                    border: Border.all(color: t.border),
                  ),
                  child: Icon(icon ?? _ToneColors.iconOf(tone),
                      size: AppIconSize.lg, color: t.ink),
                ),
              const SizedBox(height: AppSpace.s13),
              Text(
                title,
                textAlign: TextAlign.start,
                style: text.sectionTitle.copyWith(color: AppColors.heading),
              ),
              if (message != null) ...[
                const SizedBox(height: AppSpace.s6),
                Text(
                  message!,
                  style: text.caption.copyWith(color: AppColors.muted)
                      .copyWith( color: AppColors.muted),
                ),
              ],
              if (child != null) ...[
                const SizedBox(height: AppSpace.s12),
                child!,
              ],
              if (note != null || noteWidget != null) ...[
                const SizedBox(height: AppSpace.s12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.s10, vertical: AppSpace.s9),
                  decoration: BoxDecoration(
                    color: t.tint,
                    borderRadius: BorderRadius.circular(AppRadius.banner),
                    border: Border.all(color: t.border),
                  ),
                  child: noteWidget ??
                      Text(
                        note!,
                        style: text.caption.copyWith(color: AppColors.muted).copyWith( color: t.ink),
                      ),
                ),
              ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpace.s18),
              if (primaryLabel != null)
                _DialogButton(
                  label: primaryLabel!,
                  onTap: onPrimary,
                  busy: primaryBusy,
                  fill: t.action,
                  ink: AppColors.onPrimary,
                ),
              if (primaryLabel != null && secondaryLabel != null)
                const SizedBox(height: AppSpace.s8),
              if (secondaryLabel != null)
                _DialogButton(
                  label: secondaryLabel!,
                  onTap: onSecondary ?? () => Navigator.pop(context),
                  outline: true,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// زرار الدايلوج: 46 ارتفاع، راديوس 14، إما مليان بلون النغمة أو بحد 1.5.
class _DialogButton extends StatelessWidget {
  const _DialogButton({
    required this.label,
    this.onTap,
    this.busy = false,
    this.fill,
    this.ink,
    this.outline = false,
  });

  final String label;
  final VoidCallback? onTap;
  final bool busy;
  final Color? fill;
  final Color? ink;
  final bool outline;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null && !busy;
    final fg = ink ??
        (outline ? AppColors.primary : AppColors.onPrimary);
    return SizedBox(
      height: 46,
      width: double.infinity,
      child: Material(
        color: outline ? AppColors.surface : (fill ?? AppColors.primary),
        borderRadius: BorderRadius.circular(AppRadius.control),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.control),
          onTap: enabled ? onTap : null,
          child: Container(
            decoration: outline
                ? BoxDecoration(
                    borderRadius: BorderRadius.circular(AppRadius.control),
                    border: Border.all(
                        color: AppColors.inputBorder, width: AppBorder.focus),
                  )
                : null,
            alignment: Alignment.center,
            child: busy
                ? SizedBox(
                    width: AppIconSize.lg,
                    height: AppIconSize.lg,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation(fg),
                    ),
                  )
                : Text(
                    label,
                    style: AppText.of(context)
                        .button
                        .copyWith(color: enabled ? fg : AppColors.disabledText),
                  ),
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------ the calls

/// تأكيد إجراء. بترجّع true لو المستخدم أكّد.
///
/// [destructive] بتحوّل النغمة لخطر والزرار الأساسي لـ[AppColors.error]
/// — مش أحمر Material الافتراضي.
Future<bool> showOmranConfirm(
  BuildContext context, {
  required String title,
  String? message,
  String? note,
  String? confirmLabel,
  String? cancelLabel,
  bool destructive = false,
  OmranDialogTone? tone,
  IconData? icon,
}) async {
  final t = tone ?? (destructive ? OmranDialogTone.danger : OmranDialogTone.confirm);
  final result = await showDialog<bool>(
    context: context,
    barrierColor: AppColors.scrim,
    builder: (ctx) => OmranDialog(
      title: title,
      message: message,
      note: note,
      tone: t,
      icon: icon,
      primaryLabel:
          confirmLabel ?? AppLocalizations.of(context).confirmWord,
      onPrimary: () => Navigator.pop(ctx, true),
      secondaryLabel:
          cancelLabel ?? AppLocalizations.of(context).cancel,
      onSecondary: () => Navigator.pop(ctx, false),
    ),
  );
  return result ?? false;
}

/// نتيجة إجراء: نجاح أو خطأ، بزرار واحد. مفيش رد، بتقفل بالزرار أو بالبرّه.
Future<void> showOmranResult(
  BuildContext context, {
  required String title,
  String? message,
  String? note,
  OmranDialogTone tone = OmranDialogTone.success,
  String? buttonLabel,
  IconData? icon,
}) {
  return showDialog<void>(
    context: context,
    barrierColor: AppColors.scrim,
    builder: (ctx) => OmranDialog(
      title: title,
      message: message,
      note: note,
      tone: tone,
      icon: icon,
      primaryLabel: buttonLabel ?? AppLocalizations.of(context).confirmOk,
      onPrimary: () => Navigator.pop(ctx),
    ),
  );
}

/// كتابة رد أو ملاحظة جوه دايلوج. بترجّع النص، أو null لو اتقفل.
Future<String?> showOmranPrompt(
  BuildContext context, {
  required String title,
  String? message,
  String hint = '',
  /// نص مبدئي في الحقل (رد سابق مثلًا).
  String initial = '',
  String? confirmLabel,
  String? cancelLabel,
  int minLength = 3,
  int maxLines = 3,
  OmranDialogTone tone = OmranDialogTone.confirm,
}) async {
  final controller = TextEditingController(text: initial);
  final result = await showDialog<String>(
    context: context,
    barrierColor: AppColors.scrim,
    builder: (ctx) => ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (_, v, __) {
        // الزرار بيتفعّل بس لما النص يوصل الحد الأدنى — مفيش إرسال فاضي.
        final ok = v.text.trim().length >= minLength;
        final field = TextField(
          controller: controller,
          maxLines: maxLines,
          autofocus: true,
          textInputAction: TextInputAction.done,
          style: AppText.of(ctx).body.copyWith(color: AppColors.body).copyWith(color: AppColors.heading),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: AppText.of(ctx).caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.faint),
            filled: true,
            fillColor: AppColors.inputFill,
            contentPadding: const EdgeInsets.symmetric(
                horizontal: AppSpace.s12, vertical: AppSpace.s11),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadius.field),
              borderSide: const BorderSide(color: AppColors.inputBorder),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadius.field),
              borderSide: const BorderSide(
                  color: AppColors.accent, width: AppBorder.focus),
            ),
          ),
        );
        return OmranDialog(
          title: title,
          message: message,
          tone: tone,
          icon: Icons.edit_outlined,
          primaryLabel:
              confirmLabel ?? AppLocalizations.of(context).sendWord,
          onPrimary: ok ? () => Navigator.pop(ctx, v.text.trim()) : null,
          secondaryLabel:
              cancelLabel ?? AppLocalizations.of(context).cancel,
          onSecondary: () => Navigator.pop(ctx),
          child: field,
        );
      },
    ),
  );
  controller.dispose();
  return result;
}

/// سنّاكبار عمران: شريط غامق [AppColors.heading]، راديوس 14، وحركة واحدة.
void showOmranToast(
  BuildContext context,
  String message, {
  OmranDialogTone tone = OmranDialogTone.confirm,
  String? actionLabel,
  VoidCallback? onAction,
}) {
  final t = _ToneColors.of(tone);
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        behavior: SnackBarBehavior.floating,
        padding: EdgeInsets.zero,
        margin: const EdgeInsets.all(AppSpace.s16),
        duration: AppDuration.toast,
        content: Container(
          padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.s14, vertical: AppSpace.s13),
          decoration: BoxDecoration(
            color: AppColors.heading,
            borderRadius: BorderRadius.circular(AppRadius.control),
            boxShadow: AppShadow.cardRaised,
          ),
          child: Row(
            children: [
              Icon(
                tone == OmranDialogTone.error || tone == OmranDialogTone.danger
                    ? Icons.error_outline_rounded
                    : tone == OmranDialogTone.success
                        ? Icons.check_circle_outline_rounded
                        : Icons.info_outline_rounded,
                size: AppIconSize.md,
                color: t.ink == AppColors.danger || t.ink == AppColors.error
                    ? AppColors.errorBorder
                    : AppColors.stepDone,
              ),
              const SizedBox(width: AppSpace.s9),
              Expanded(
                child: Text(
                  message,
                  style: AppText.of(context)
                      .caption.copyWith(color: AppColors.muted)
                      .copyWith(color: AppColors.onAccent),
                ),
              ),
              if (actionLabel != null) ...[
                const SizedBox(width: AppSpace.s8),
                GestureDetector(
                  onTap: onAction,
                  child: Text(
                    actionLabel,
                    style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(
                          color: AppColors.stepDone),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
}

// ------------------------------------------------------------------- the banner

/// بانر داخلي في الصفحة (مش فوق الشاشة): معلومة / تحذير / خطر / نجاح.
class OmranBanner extends StatelessWidget {
  const OmranBanner({
    super.key,
    required this.message,
    this.tone = OmranBannerTone.info,
    this.icon,
    this.iconPaths,
    this.actionLabel,
    this.onAction,
  });

  final String message;
  final OmranBannerTone tone;
  final IconData? icon;

  /// أيقونة من مسارات `OmranIcons` — بتغلب [icon] لو موجودة.
  final String? iconPaths;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    late final Color bg;
    late final Color fg;
    late final Color border;
    switch (tone) {
      case OmranBannerTone.warning:
        bg = AppColors.warmBg;
        fg = AppColors.warm;
        border = AppColors.warmBorder;
      case OmranBannerTone.danger:
        bg = AppColors.dangerBg;
        fg = AppColors.danger;
        border = AppColors.dangerBorder;
      case OmranBannerTone.success:
        bg = AppColors.successBg;
        fg = AppColors.success;
        border = AppColors.successBorder;
      case OmranBannerTone.info:
        bg = AppColors.cardTop;
        fg = AppColors.body;
        border = AppColors.inputBorder;
    }
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.s12, vertical: AppSpace.s11),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.banner),
        border: Border.all(color: border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (iconPaths != null)
            AppIcon(iconPaths!, size: AppIconSize.md, color: fg)
          else
            Icon(icon ?? _bannerIcon(tone), size: AppIconSize.md, color: fg),
          const SizedBox(width: AppSpace.s8),
          Expanded(
            child: Text(
              message,
              style: AppText.of(context)
                  .caption.copyWith(color: AppColors.muted)
                  .copyWith( color: fg),
            ),
          ),
          if (actionLabel != null) ...[
            const SizedBox(width: AppSpace.s8),
            GestureDetector(
              onTap: onAction,
              child: Text(
                actionLabel!,
                style: AppText.of(context)
                    .caption
                    .copyWith(color: fg),
              ),
            ),
          ],
        ],
      ),
    );
  }

  static IconData _bannerIcon(OmranBannerTone tone) {
    switch (tone) {
      case OmranBannerTone.warning:
        return Icons.schedule_rounded;
      case OmranBannerTone.danger:
        return Icons.error_outline_rounded;
      case OmranBannerTone.success:
        return Icons.check_circle_outline_rounded;
      case OmranBannerTone.info:
        return Icons.info_outline_rounded;
    }
  }
}
