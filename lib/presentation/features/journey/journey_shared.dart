import 'package:flutter/material.dart';
import '../../../core/theme/theme.dart';
import '../../../widgets/omran_back_button.dart';
import '../../../widgets/app_image.dart';


/// Shared pieces for the order journey screens. Each exists once.

/// Pushed-screen app bar: back chevron, centred title, trailing reference.
class JourneyAppBar extends StatelessWidget implements PreferredSizeWidget {
  const JourneyAppBar(
      {super.key,
      required this.title,
      this.reference,
      this.subtitle,
      this.stacked = false,
      this.background});

  final String title;
  final String? reference;
  final String? subtitle;

  /// الهيدر المكدّس: العنوان ٢٠/٧٠٠ والرقم تحته في نفس البلوك، ومحاذاة
  /// للبداية — بدل عنوان في نص الشاشة ورقم في الطرف التاني.
  /// افتراضيًا false، فمفيش شاشة تانية بتتغير.
  final bool stacked;

  /// لون الهيدر. افتراضيًا ورقة التطبيق، والشاشات اللي على الأرضية الكريمية
  /// بتعدّيه عشان مايبانش خط فاصل بين الهيدر والصفحة.
  final Color? background;

  @override
  Size get preferredSize => Size.fromHeight(stacked ? 66 : 48);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: background ?? AppColors.page,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: !stacked && (reference == null || reference!.isEmpty),
      titleSpacing: stacked
          ? 0
          : (reference != null && reference!.isNotEmpty
                ? AppSpace.s8
                : NavigationToolbar.kMiddleSpacing),
      leadingWidth: 56,
      leading: const Padding(
        padding: EdgeInsetsDirectional.only(start: 12),
        child: OmranBackButton(),
      ),
      title: stacked
          ? Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // السلم: عنوان الشاشة ٢٠/٧٠٠، والرقم ١٠/٤٠٠ تحته.
                // العنوان بيصغر بدل ما يتقطع على الشاشات الضيقة.
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(title,
                      maxLines: 1,
                      softWrap: false,
                      style:
                          AppText.of(context).pageTitle.copyWith(color: AppColors.heading)),
                ),
                if (reference != null && reference!.isNotEmpty)
                  Text(reference!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.of(context)
                          .caption.copyWith(color: AppColors.muted)
                          .copyWith(color: AppColors.fieldLabel)),
              ],
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // العنوان بيصغر بدل ما يتقطع على الشاشات الضيقة.
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(title,
                      maxLines: 1,
                      softWrap: false,
                      style: AppText.of(context)
                          .pageTitle
                          .copyWith(color: AppColors.heading)),
                ),
                if (subtitle != null && (reference == null || reference!.isEmpty))
                  Text(subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.of(context).caption.copyWith(color: AppColors.muted)
                          .copyWith(color: AppColors.disabledText)),
              ],
            ),
      actions: [
        // كود الطلب في شيب صغير على الشمال، والعنوان على اليمين.
        if (!stacked && reference != null && reference!.isNotEmpty)
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 130),
                child: Container(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: AppSpace.s10,
                    vertical: AppSpace.s4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.inputFill,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(reference!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.of(context)
                          .caption
                          .copyWith(
                            color: AppColors.body,
                            fontWeight: FontWeight.w600,
                          )),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Label right / value left row used by fact tables.
class FactRow extends StatelessWidget {
  const FactRow({
    super.key,
    required this.label,
    required this.value,
    this.amount = false,
    this.valueColor,
    this.last = false,
  });

  final String label;
  final String value;
  final bool amount;
  final Color? valueColor;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 7),
      decoration: BoxDecoration(
        border: last
            ? null
            : const Border(
                bottom: BorderSide(color: AppColors.rowLine)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 3,
            child: Text(value,
                textAlign: TextAlign.start,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: (amount
                        ? AppText.of(context).body.copyWith(color: AppColors.body)
                        : AppText.of(context).caption.copyWith(color: AppColors.muted))
                    .copyWith(
                  color: valueColor ?? AppColors.heading)),
          ),
          const SizedBox(width: AppSpace.x2),
          // الليبل بيلف بدل ما يزنق القيمة في عمود ضيق.
          Flexible(
            flex: 3,
            child: Text(label,
                textAlign: TextAlign.end,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.muted)),
          ),
        ],
      ),
    );
  }
}

/// 1–3 stage photos in a row; a lone photo spans at 128 height.
class StagePhotoRail extends StatelessWidget {
  const StagePhotoRail({super.key, required this.urls, this.onTap});

  final List<String> urls;
  final void Function(int index)? onTap;

  @override
  Widget build(BuildContext context) {
    if (urls.isEmpty) return const SizedBox.shrink();
    final single = urls.length == 1;
    return Row(
      children: [
        for (var i = 0; i < urls.length && i < 3; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: Semantics(
              button: onTap != null,
              label: 'افتح الصورة ${i + 1}',
              child: GestureDetector(
                onTap: onTap == null ? null : () => onTap!(i),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    height: single ? 128 : 92,
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.hairline),
                      color: AppColors.cardTop,
                    ),
                    child: AppImage(url: urls[i]),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Dashed signature target; becomes the signed receipt when [signed].
class SignatureTarget extends StatelessWidget {
  const SignatureTarget({
    super.key,
    required this.onTap,
    this.signedName,
    this.signedLine,
  });

  final VoidCallback onTap;
  final String? signedName;
  final String? signedLine;

  @override
  Widget build(BuildContext context) {
    final signed = signedName != null;
    return GestureDetector(
      onTap: signed ? null : onTap,
      child: CustomPaint(
        painter: _DashPainter(),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.signatureBg,
            borderRadius: BorderRadius.circular(14),
          ),
          child: signed
              ? Column(
                  children: [
                    Text(signedName!,
                        style: AppText.of(context).body.copyWith(color: AppColors.body).copyWith(
                            color: AppColors.heading)),
                    if (signedLine != null)
                      Text(signedLine!,
                          style: AppText.of(context).caption.copyWith(color: AppColors.muted)
                              .copyWith(color: AppColors.disabledText)),
                  ],
                )
              : Column(
                  children: [
                    const Icon(Icons.draw, size: 20, color: AppColors.accent),
                    const SizedBox(height: 6),
                    Text('اضغط لتوقّع هنا',
                        style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(
                            color: AppColors.primary)),
                    const SizedBox(height: 4),
                    Text('التوقيع بيتسجّل بتاريخ الجهاز',
                        style: AppText.of(context).caption.copyWith(color: AppColors.muted)
                            .copyWith(color: AppColors.disabledText)),
                  ],
                ),
        ),
      ),
    );
  }
}

class _DashPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.dash
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final r = RRect.fromRectAndRadius(
        Offset.zero & size, const Radius.circular(14));
    // Dashed rounded rect approximation: draw path with dash via PathMetric.
    final path = Path()..addRRect(r);
    for (final m in path.computeMetrics()) {
      var d = 0.0;
      while (d < m.length) {
        canvas.drawPath(m.extractPath(d, d + 5), paint);
        d += 8;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Quiet centred footer line used across journey screens.
class JourneyFooter extends StatelessWidget {
  const JourneyFooter({super.key, required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 8),
        child: Center(
          child: Text(text,
              style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.disabledText)),
        ),
      );
}

/// Section header: label + optional note on the far side.
class JourneySectionHeader extends StatelessWidget {
  const JourneySectionHeader({super.key, required this.title, this.note});
  final String title;
  final String? note;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(title, style: AppText.of(context).sectionTitle.copyWith(color: AppColors.heading))),
        if (note != null)
          Text(note!,
              style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.disabledText)),
      ],
    );
  }
}

/// Pinned bottom action bar.
class JourneyActionBar extends StatelessWidget {
  const JourneyActionBar({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 9, 16, 12),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.hairline)),
      ),
      child: SafeArea(
        top: false,
        child: Row(children: children),
      ),
    );
  }
}

/// Small status chip variants used by journey screens.
class JourneyChip extends StatelessWidget {
  const JourneyChip({
    super.key,
    required this.label,
    this.fg = AppColors.success,
    this.bg = AppColors.successTint,
  });
  final String label;
  final Color fg;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(label,
          style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(
              color: fg)),
    );
  }
}
