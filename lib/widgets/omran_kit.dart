library;

import 'package:flutter/material.dart';

import '../core/kit/app_icons.dart';
import '../core/theme/theme.dart';

/// ودجتس الشاشات الخمسة (المحادثة، الطلبات، الحساب، عن عمران، إثبات التحويل).
///
/// كلها على السلم: ٢٠ عنوان · ١٦ عنوان كارت · ١٤ نص · ١٢ ليبل · ١٠ ميتا · ٩.٥ شيب،
/// والمسافات ٤/٨/١٠/١٢/١٦/٢٤. كل لون من [AppColors] وكل مسافة من [AppSpace].

/// عنوان مجموعة: كلمة صغيرة + سطر رفيع يكمّل السطر.
class OmranGroupLabel extends StatelessWidget {
  const OmranGroupLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.s8, top: AppSpace.s4),
      child: Row(
        children: [
          Text(
            text,
            style: AppType.of(context).sectionHead.copyWith(
                  color: AppColors.labelSection,
                  fontSize: OmranType.groupLabel,
                  height: 1.4,
                ),
          ),
          const SizedBox(width: AppSpace.s8),
          const Expanded(child: Divider(height: 1, color: AppColors.hairline)),
        ],
      ),
    );
  }
}

/// كارت مجموعة: سطح واحد، وصفوف مفصولة بخط رفيع.
class OmranGroupCard extends StatelessWidget {
  const OmranGroupCard({
    super.key,
    required this.children,
    this.padding =
        const EdgeInsets.symmetric(horizontal: AppSpace.s14),
  });

  final List<Widget> children;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) {
        rows.add(const Divider(height: 1, color: AppColors.dividerSoft));
      }
      rows.add(children[i]);
    }
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.hairline),
        boxShadow: AppShadow.card,
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows),
    );
  }
}

/// صف واحد: مربع أيقونة ٣٤، ليبل ١٤، ميتا ١٠ تحته، وشريحة أو سهم في الطرف.
class OmranListRow extends StatelessWidget {
  const OmranListRow({
    super.key,
    required this.label,
    this.icon,
    this.iconPaths,
    this.meta,
    this.chip,
    this.chevron = true,
    this.onTap,
    this.danger = false,
  }) : assert(icon != null || iconPaths != null);

  final String label;
  final IconData? icon;
  final String? iconPaths;
  final String? meta;

  /// شريحة صغيرة جنب الليبل (حالة الطلب مثلًا). لو موجودة مفيش سهم.
  final Widget? chip;
  final bool chevron;
  final VoidCallback? onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final ink = danger ? AppColors.error : AppColors.body;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s10),
        child: Row(
          children: [
            Container(
              width: AppSize.iconButton,
              height: AppSize.iconButton,
              decoration: BoxDecoration(
                color: danger ? AppColors.errorTint : AppColors.accentSoft,
                borderRadius: BorderRadius.circular(AppRadius.tile),
                border: Border.all(
                    color: danger
                        ? AppColors.errorBorder
                        : AppColors.iconSquareBorder),
              ),
              child: Center(
                child: iconPaths != null
                    ? AppIcon(iconPaths!,
                        size: AppIconSize.md,
                        color: danger ? AppColors.error : AppColors.primary)
                    : Icon(icon,
                        size: AppIconSize.md,
                        color: danger ? AppColors.error : AppColors.primary),
              ),
            ),
            const SizedBox(width: AppSpace.s10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: AppText.of(context)
                          .body
                          .copyWith(color: ink, height: 1.5)),
                  if (meta != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 1),
                      child: Text(meta!, style: AppText.of(context).tiny),
                    ),
                ],
              ),
            ),
            if (chip != null) ...[
              const SizedBox(width: AppSpace.s8),
              chip!,
            ] else if (chevron)
              // في RTL السهم بيتقلب لوحده، فـchevron_right بيطلع شايل لليسار.
              const Icon(Icons.chevron_right,
                  size: AppIconSize.md, color: AppColors.faint),
          ],
        ),
      ),
    );
  }
}

/// تابات (الحالية / المسودات / المنتهية) على سكة واحدة.
class OmranTabStrip extends StatelessWidget {
  const OmranTabStrip({
    super.key,
    required this.labels,
    required this.index,
    required this.onChanged,
  });

  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpace.s3),
      decoration: BoxDecoration(
        color: AppColors.cardBottom.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(AppRadius.control),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(i),
                behavior: HitTestBehavior.opaque,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: AppSpace.s7),
                  decoration: BoxDecoration(
                    color: i == index ? AppColors.surface : Colors.transparent,
                    borderRadius: BorderRadius.circular(AppRadius.row),
                    boxShadow: i == index ? AppShadow.segmented : null,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    labels[i],
                    style: AppType.of(context).chipLabel.copyWith(
                          color: i == index
                              ? AppColors.heading
                              : AppColors.fieldLabel,
                          fontWeight:
                              i == index ? FontWeight.w700 : FontWeight.w600,
                        ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// فقاعة رسالة. [mine] على الشمال والوارد على اليمين — نفس اتجاه التطبيق
/// (`AlignmentDirectional.centerEnd` للصادر في RTL = شمال).
class OmranChatBubble extends StatelessWidget {
  const OmranChatBubble({
    super.key,
    required this.text,
    required this.mine,
    this.time,
  });

  final String text;
  final bool mine;
  final String? time;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment:
          mine ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.76,
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.s11, vertical: AppSpace.s9),
          decoration: BoxDecoration(
            color: mine ? AppColors.accentSoft : AppColors.surface,
            border: Border.all(
                color: mine ? AppColors.warmBorder : AppColors.hairline),
            borderRadius: BorderRadiusDirectional.only(
              topStart: const Radius.circular(AppRadius.control),
              topEnd: const Radius.circular(AppRadius.control),
              bottomStart: Radius.circular(mine ? AppRadius.control : 5),
              bottomEnd: Radius.circular(mine ? 5 : AppRadius.control),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                text,
                style: AppText.of(context).bodyMedium.copyWith(
                      color: AppColors.heading,
                      height: 1.6,
                    ),
              ),
              if (time != null)
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Text(
                    time!,
                    style: AppText.of(context)
                        .tiny
                        .copyWith(color: AppColors.disabledText, fontSize: AppFont.chip),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// شريط الكتابة: مرفق ٣٤، حقل ٣٨، إرسال ٣٨.
class OmranComposer extends StatelessWidget {
  const OmranComposer({
    super.key,
    required this.controller,
    required this.onSend,
    this.onAttach,
    this.hint = 'اكتب رسالتك',
    this.enabled = true,
  });

  final TextEditingController controller;
  final VoidCallback onSend;
  final VoidCallback? onAttach;
  final String hint;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.s12, vertical: AppSpace.s9),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.hairline)),
      ),
      child: Row(
        children: [
          if (onAttach != null) ...[
            InkWell(
              onTap: onAttach,
              borderRadius: BorderRadius.circular(AppRadius.pill),
              child: Container(
                width: AppSize.iconButton,
                height: AppSize.iconButton,
                decoration: BoxDecoration(
                  color: AppColors.inputFill,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.inputBorder),
                ),
                child: const Icon(Icons.photo_camera_outlined,
                    size: AppIconSize.md, color: AppColors.primary),
              ),
            ),
            const SizedBox(width: AppSpace.s8),
          ],
          Expanded(
            child: SizedBox(
              height: 38,
              child: TextField(
                controller: controller,
                enabled: enabled,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => onSend(),
                style: AppText.of(context)
                    .bodyMedium
                    .copyWith(color: AppColors.heading),
                decoration: InputDecoration(
                  hintText: hint,
                  hintStyle:
                      AppText.of(context).caption.copyWith(color: AppColors.faint),
                  filled: true,
                  fillColor: AppColors.inputFill,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.s12, vertical: AppSpace.s9),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    borderSide: const BorderSide(color: AppColors.inputBorder),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    borderSide: const BorderSide(color: AppColors.inputBorder),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    borderSide: const BorderSide(
                        color: AppColors.accent, width: AppBorder.focus),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpace.s8),
          InkWell(
            onTap: enabled ? onSend : null,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: Container(
              width: 38,
              height: 38,
              decoration: const BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.send_rounded,
                  size: AppIconSize.md, color: AppColors.onAccent),
            ),
          ),
        ],
      ),
    );
  }
}

/// مربع رفع صورة التحويل.
class OmranUploadBox extends StatelessWidget {
  const OmranUploadBox({
    super.key,
    required this.label,
    this.hint,
    this.onTap,
    this.fileName,
  });

  final String label;
  final String? hint;
  final VoidCallback? onTap;

  /// لو الصورة اترفعت، بنعرض اسمها بدل الدعوة للرفع.
  final String? fileName;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.control),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.s12, vertical: AppSpace.s16),
        decoration: BoxDecoration(
          color: AppColors.cardTop,
          borderRadius: BorderRadius.circular(AppRadius.control),
          border: Border.all(color: AppColors.dashedBorder),
        ),
        child: Column(
          children: [
            Icon(fileName == null ? Icons.upload_rounded : Icons.check_circle_outline_rounded,
                size: AppIconSize.xl, color: AppColors.primary),
            const SizedBox(height: AppSpace.s6),
            Text(
              fileName ?? label,
              textAlign: TextAlign.center,
              style: AppText.of(context).caption.copyWith(
                    color: AppColors.muted,
                    fontSize: AppFont.caption,
                  ),
            ),
            if (hint != null && fileName == null)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(hint!, style: AppText.of(context).tiny),
              ),
          ],
        ),
      ),
    );
  }
}

/// المبلغ المطلوب: ليبل ١٢، الرقم ٢٠/٧٠٠، وسطر صغير تحته.
class OmranAmountBlock extends StatelessWidget {
  const OmranAmountBlock({
    super.key,
    required this.label,
    required this.amount,
    this.note,
  });

  final String label;
  final String amount;
  final String? note;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpace.s14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.hairline),
        boxShadow: AppShadow.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppText.of(context).caption),
          const SizedBox(height: AppSpace.s3),
          Text(amount, style: AppText.of(context).title.copyWith(height: 1.2)),
          if (note != null)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(note!, style: AppText.of(context).tiny),
            ),
        ],
      ),
    );
  }
}

/// سطر مفتاح وقيمة: الليبل ١٢ رمادي، القيمة ١٢/٦٠٠ غامق، والاتنين جنب بعض.
class OmranKvLine extends StatelessWidget {
  const OmranKvLine({
    super.key,
    required this.label,
    required this.value,
    this.last = false,
  });

  final String label;
  final String value;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s7),
      decoration: BoxDecoration(
        border: last
            ? null
            : const Border(bottom: BorderSide(color: AppColors.dividerSoft)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text(label, style: AppText.of(context).caption),
          const SizedBox(width: AppSpace.s7),
          Expanded(
            child: Text(
              value,
              style: AppText.of(context).caption.copyWith(
                    color: AppColors.heading,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

/// أدوار السلم الخمسة + الشيب، معلنة بأسمائها بدل أرقام سايبة في الشاشات.
///
/// لو حبيت تنقلها لملف الخطوط، ضيف في [AppType] على `app_typography.dart`:
/// ```dart
/// TextStyle get groupLabel => _style(
///     size: 12, weight: FontWeight.w700, height: 1.4,
///     color: AppColors.labelSection);
/// ```
abstract final class OmranType {
  static const double screenTitle = 20;
  static const double cardTitle = 16;
  static const double body = 14;
  static const double label = 12;
  static const double meta = 10;
  static const double pill = 9.5;

  /// عنوان مجموعة صغيرة فوق كارت — ١٢/٧٠٠.
  static const double groupLabel = 12;
}

/// أيقونات SVG من مجموعة التطبيق بيحتاجها الكيت.
abstract final class OmranKitIcons {
  static const String money =
      "<circle cx='12' cy='12' r='8'/><path d='M12 8v8M9.5 10h4a1.8 1.8 0 010 3.6h-4'/>";
}

/// رقم أو كود لاتيني جوه نص عربي.
String omranLtr(String value) => '\u2066$value\u2069';
