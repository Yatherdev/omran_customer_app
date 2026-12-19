import '../../../core/formatters.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../data/delivery_repository.dart';
import '../../../data/models.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/feedback.dart';
import '../../../widgets/app_field.dart';
import '../../../data/realtime_db_tick.dart';
import '../../../core/error_log.dart';
import '../../../core/theme/theme.dart';

final _deliveryProvider = FutureProvider.family<Delivery?, String>((
  ref,
  requestId,
) {
  ref.watch(realtimeDbTickProvider);
  return ref.watch(deliveryRepositoryProvider).fetchDelivery(requestId);
});

/// التسليم والتركيب والضمان: confirm receipt, star rating +
/// review, warranty card, maintenance/complaint entry point.
class DeliveryScreen extends ConsumerStatefulWidget {
  const DeliveryScreen({super.key, required this.requestId});

  final String requestId;

  @override
  ConsumerState<DeliveryScreen> createState() => _DeliveryScreenState();
}

class _DeliveryScreenState extends ConsumerState<DeliveryScreen> {
  int _rating = 0;
  final _review = TextEditingController();
  bool _saving = false;
  bool _loaded = false;

  @override
  void dispose() {
    _review.dispose();
    super.dispose();
  }

  void _prefill(Delivery? d) {
    if (_loaded || d == null) return;
    _loaded = true;
    _rating = d.rating ?? 0;
    _review.text = d.review ?? '';
  }

  Future<void> _submit() async {
    setState(() => _saving = true);
    try {
      await ref
          .read(deliveryRepositoryProvider)
          .submitDelivery(
            requestId: widget.requestId,
            rating: _rating == 0 ? null : _rating,
            review: _review.text.trim().isEmpty ? null : _review.text.trim(),
          );
      ref.invalidate(_deliveryProvider(widget.requestId));
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('شكراً - قيّمنا تجربتك')));
      }
    } catch (e) {
      logError('delivery_screen._submit', e);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('حصلت مشكلة، جرّب تاني.')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final delivery = ref.watch(_deliveryProvider(widget.requestId));

    return Scaffold(
      appBar: AppBar(title: const Text('الاستلام والضمان')),
      body: delivery.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => AppErrorState(
          title: 'مش قادرين نحمّل بيانات التسليم',
          onRetry: () => ref.invalidate(_deliveryProvider(widget.requestId)),
        ),
        data: (d) {
          _prefill(d);
          if (d == null) {
            return Center(
              child: Padding(
                padding: EdgeInsets.all(AppSpace.screenPadding),
                child: Text(
                  'التسليم لسه ما اتسجلش عندنا. أول ما فريق الورشة '
                  'يسلّم الطلب هتقدر تقيّم هنا.',
                  style: AppText.of(context).bodyMedium,
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          final warrantyEnd = d.warrantyEnd;
          final warrantyActive =
              warrantyEnd != null &&
              DateTime.tryParse(warrantyEnd)?.isAfter(DateTime.now()) == true;

          return ListView(
            padding: const EdgeInsets.all(AppSpace.screenPadding),
            children: [
              // Receipt confirmation.
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.local_shipping_outlined,
                          color: AppColors.sage700,
                        ),
                        const SizedBox(width: AppSpace.x2),
                        Text('الاستلام', style: AppText.of(context).section),
                      ],
                    ),
                    const SizedBox(height: AppSpace.x2),
                    Text(
                      d.deliveredAt.isNotEmpty
                          ? 'تم الاستلام ${toArabicDigits(DateFormat('d MMMM y', 'ar').format(DateTime.parse(d.deliveredAt).toLocal()))}'
                          : 'الورشة هي اللي بتسجّل التسليم. أول ما يتسجّل هتشوف '
                                'تفاصيله هنا وتقدر تقيّم التجربة.',
                      style: AppText.of(context).body,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.x4),

              // Rating + review.
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('قيّم تجربتك', style: AppText.of(context).section),
                    const SizedBox(height: AppSpace.x3),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 1; i <= 5; i++)
                          IconButton(
                            tooltip: 'تقييم $i من ٥',
                            onPressed: () =>
                                setState(() => _rating = _rating == i ? 0 : i),
                            icon: Icon(
                              i <= _rating ? Icons.star : Icons.star_border,
                              color: AppColors.accentGold,
                              size: 32,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpace.x2),
                    AppTextField(
                      controller: _review,
                      label: 'اكتب تعليقك (اختياري)',
                      hint: 'إيه اللي عجبك وإيه اللي ممكن يتحسن',
                      maxLines: 3,
                    ),
                    const SizedBox(height: AppSpace.x4),
                    AppButton(
                      label: 'إرسال التقييم',
                      loading: _saving,
                      onPressed: _submit,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.x4),

              // Warranty card.
              AppCard(
                fillColor: AppColors.sage100,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.verified_outlined,
                          color: AppColors.sage700,
                        ),
                        const SizedBox(width: AppSpace.x2),
                        Text(
                          'بطاقة الضمان',
                          style: AppText.of(context).section,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpace.x2),
                    Text(
                      warrantyEnd == null
                          ? 'الضمان بيبدأ من تاريخ الاستلام الموقع.'
                          : warrantyActive
                          ? 'سارية لحد ${toArabicDigits(DateFormat('d MMMM y', 'ar').format(DateTime.parse(warrantyEnd)))}'
                          : 'انتهت في ${toArabicDigits(DateFormat('d MMMM y', 'ar').format(DateTime.parse(warrantyEnd)))}',
                      style: AppText.of(context).body.copyWith(
                        color: warrantyActive
                            ? AppColors.sage800
                            : AppColors.textBrown,
                      ),
                    ),
                    if (d.warrantyMonths != null) ...[
                      const SizedBox(height: AppSpace.x1),
                      Text(
                        'مدة الضمان: ${d.warrantyMonths} شهور',
                        style: AppText.of(context).caption,
                      ),
                    ],
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton(
                        onPressed: () =>
                            context.push('/account/legal/replacement'),
                        child: const Text('سياسة الضمان'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.x4),

              // Maintenance / complaint entry.
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'مشكلة بعد التسليم؟',
                      style: AppText.of(context).section,
                    ),
                    const SizedBox(height: AppSpace.x2),
                    Text(
                      'ارفع صورة للمشكلة من صفحة الشكاوى وهنرب عليك في خلال ساعات العمل.',
                      style: AppText.of(context).caption,
                    ),
                    const SizedBox(height: AppSpace.x3),
                    OutlinedButton.icon(
                      onPressed: () =>
                          context.push('/account/complaint?kind=صيانة'),
                      icon: const Icon(Icons.build_outlined),
                      label: const Text('طلب صيانة أو شكوى'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textBrown,
                        side: const BorderSide(color: AppColors.oak400),
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpace.x3,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.x6),
            ],
          );
        },
      ),
    );
  }
}
