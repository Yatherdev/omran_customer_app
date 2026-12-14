// هيدر صفحة تفاصيل الطلب: «متابعة الطلب» + رقم الطلب + شيب الحالة + شريط الخطوات الأفقي.
// مفيش هنا أي حساب constraints: كل حاجة Row/Expanded بارتفاع معروف.
import 'package:flutter/material.dart';

import '../../../../theme/app_tokens.dart';

class OrderDetailsHeader extends StatelessWidget {
  const OrderDetailsHeader({
    super.key,
    required this.orderNumber,
    required this.statusLabel,
    this.currentStep = 0,
  });

  /// رقم الطلب زي ما هو في الباك (5B2093).
  final String orderNumber;

  /// نص شيب الحالة (تم الإرسال / مراجعة فنية / عرض السعر جاهز …).
  final String statusLabel;

  /// الخطوة الحالية من 0 لـ3. النقط اللي قبلها بتتقفل مليانة.
  final int currentStep;

  static const List<String> _steps = <String>[
    'استلام الطلب',
    'مراجعة فنية',
    'عرض السعر',
    'تأكيد التنفيذ',
  ];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.rowPadH),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'متابعة الطلب',
            style: TextStyle(
              fontSize: 11.5,
              height: 1.2,
              fontWeight: FontWeight.w400,
              color: AppColors.ink3,
            ),
          ),
          const SizedBox(height: AppSpace.x2),
          Row(
            children: [
              Expanded(
                child: Text(
                  'طلب رقم $orderNumber',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 25,
                    height: 1.25,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
              ),
              const SizedBox(width: AppSpace.x2),
              _StatusChip(label: statusLabel),
            ],
          ),
          const SizedBox(height: AppSpace.x4),
          Row(
            children: [
              for (var i = 0; i < _steps.length; i++)
                _Step(
                  label: _steps[i],
                  done: i < currentStep,
                  first: i == 0,
                  last: i == _steps.length - 1,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// شيب الحالة: خلفية accentSoft ونص accent.
class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.accentSoft,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        maxLines: 1,
        style: const TextStyle(
          fontSize: 12,
          height: 1.2,
          fontWeight: FontWeight.w600,
          color: AppColors.accent,
        ),
      ),
    );
  }
}

/// خطوة واحدة: خط + نقطة + خط، وتحتها الاسم.
/// كل جزء جوه Row بارتفاع ثابت، فمفيش IntrinsicHeight ولا constraints مفتوحة.
class _Step extends StatelessWidget {
  const _Step({
    required this.label,
    required this.done,
    required this.first,
    required this.last,
  });

  final String label;
  final bool done;
  final bool first;
  final bool last;

  static const double _dot = 15;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 1.5,
                  color: first ? Colors.transparent : AppColors.divider,
                ),
              ),
              Container(
                width: _dot,
                height: _dot,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: done ? AppColors.accent : Colors.transparent,
                  border: done
                      ? null
                      : Border.all(color: AppColors.divider, width: 1.6),
                ),
              ),
              Expanded(
                child: Container(
                  height: 1.5,
                  color: last ? Colors.transparent : AppColors.divider,
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 10.5,
              height: 1.2,
              fontWeight: FontWeight.w500,
              color: done ? AppColors.ink2 : AppColors.ink3,
            ),
          ),
        ],
      ),
    );
  }
}
