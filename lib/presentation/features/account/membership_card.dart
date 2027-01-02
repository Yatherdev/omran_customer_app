import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../../../core/ui_copy.dart';
import '../../../l10n/app_localizations.dart';

/// كارت عضوية عمران: كارت بنك فخم بنسبة كارت حقيقي.
///
/// كريمي ورمل بس (مفيش أي سطح غامق): تدرّج خفيف من الكريمي للرملي، إطار
/// ذهبي-رملي رفيع، وظل ناعم فالكارت طالع فوق الصفحة. اللوجو كبير وهو بطل
/// الكارت، والاسم والموبايل تحت زي بيانات حامل الكارت، وسطر «عضوية عمران»
/// صغير تحت شمال. سقف عمران الباهت جوه الكارت عمق مش زخرفة.
class MembershipCard extends StatelessWidget {
  const MembershipCard({
    super.key,
    required this.name,
    required this.phone,
    this.footer,
    this.onTap,
  });

  final String name;
  final String phone;
  final String? footer;
  final VoidCallback? onTap;

  /// نسبة كارت بنك حقيقي.
  static const double aspectRatio = 1.586;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = width / aspectRatio;
        return SizedBox(
          height: height,
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(18),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Ink(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                    colors: [
                      AppColors.membershipCardTop,
                      AppColors.membershipCardBottom,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: AppColors.brass.withValues(alpha: 0.55),
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: AppColors.shadow,
                      blurRadius: 18,
                      offset: Offset(0, 8),
                    ),
                  ],
                ),
                child: Stack(
                  children: [
                    // سقف عمران باهت جوه الكارت (عمق، مش زخرفة).
                    Positioned.fill(
                      child: CustomPaint(painter: _RoofWatermark()),
                    ),
                    Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        18,
                        14,
                        18,
                        16,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              SvgPicture.asset(
                                'assets/brand/omran-lockup-dark.svg',
                                width: width * 0.34,
                              ),
                              const Spacer(),
                              const Padding(
                                padding: EdgeInsets.only(top: AppSpace.s2),
                                child: Icon(
                                  Icons.edit_outlined,
                                  size: AppIconSize.md,
                                  color: AppColors.brass,
                                ),
                              ),
                            ],
                          ),
                          const Spacer(),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppText.of(context).sectionTitle
                                        .copyWith(color: AppColors.heading)
                                        .copyWith(color: AppColors.heading),
                                  ),
                                  if (phone.trim().isNotEmpty) ...[
                                    const SizedBox(height: AppSpace.s2),
                                    Text(
                                      formatPhoneLatin(phone),
                                      style: AppText.of(context).caption
                                          .copyWith(color: AppColors.muted)
                                          .copyWith(color: AppColors.muted),
                                    ),
                                  ],
                                ],
                              ),
                              const Spacer(),
                              Padding(
                                padding: const EdgeInsets.only(bottom: AppSpace.s2),
                                child: Text(
                                  footer ??
                                      uiCopy(
                                        AppLocalizations.of(context),
                                        ar: 'عضوية عمران',
                                        en: 'Omran membership',
                                      ),
                                  style: AppText.of(context).caption
                                      .copyWith(color: AppColors.muted)
                                      .copyWith(color: AppColors.accent),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// سقف عمران كخط باهت جوه الكارت: عمق من غير أي زخرفة.
class _RoofWatermark extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.primary.withValues(alpha: 0.055)
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.height * 0.16
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path()
      ..moveTo(size.width * 0.02, size.height * 0.80)
      ..lineTo(size.width * 0.42, size.height * 0.20)
      ..lineTo(size.width * 0.80, size.height * 0.62);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
