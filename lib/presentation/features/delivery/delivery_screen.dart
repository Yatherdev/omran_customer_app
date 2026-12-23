import '../../../core/formatters.dart';
import '../../../widgets/app_loading_bar.dart';
import '../../../widgets/omran_back_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'delivery_view.dart';
import '../../../widgets/omran_kit.dart';
import 'package:intl/intl.dart';

import '../../../data/delivery_repository.dart';
import '../../../data/models.dart';
import '../../../widgets/app_refresh.dart';
import '../../../widgets/app_feedback.dart';
import '../../../widgets/app_field.dart';
import '../../../data/realtime_db_tick.dart';
import '../../../core/app_failure.dart';
import '../../../core/error_log.dart';
import '../../../core/theme/theme.dart';
import '../../../widgets/omran_dialogs.dart';

final _deliveryProvider = FutureProvider.autoDispose.family<Delivery?, String>((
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
    // ضغطة واحدة: الزرار جوه الفيو ملهوش حالة تحميل، فبنمنع التكرار هنا.
    if (_saving) return;
    // تقييم من غير نجوم ومن غير كلام مش تقييم: بنوضّح للعميل بدل ما السيرفر
    // يرفض ويطلع رسالة عامة.
    if (_rating == 0 && _review.text.trim().isEmpty) {
      showOmranToast(context, 'اختار نجوم أو اكتب تعليق، وبعدها ابعت.');
      return;
    }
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
        showOmranToast(context, 'شكراً - قيّمنا تجربتك');
      }
    } catch (e) {
      logError('delivery_screen._submit', e);
      if (mounted) {
        showOmranToast(context, failureFrom(e).message);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final delivery = ref.watch(_deliveryProvider(widget.requestId));

    return Scaffold(
      appBar: AppBar(
        leading: const Padding(
          padding: EdgeInsetsDirectional.only(start: 12),
          child: OmranBackButton(),
        ),
        leadingWidth: 56,
        toolbarHeight: 48,title: const Text('الاستلام والضمان')),
      body: AppRefresh(
        onRefresh: () => refreshAll(ref, [_deliveryProvider(widget.requestId)]),
        child: delivery.when(
          loading: () => const AppLoadingBar(),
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
                    style: AppText.of(context).body.copyWith(color: AppColors.body),
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            }
            final warrantyEnd = d.warrantyEnd;
            final warrantyActive =
                warrantyEnd != null &&
                DateTime.tryParse(warrantyEnd)?.isAfter(DateTime.now()) == true;
            // tryParse: نص مش ISO مايكسرش الشاشة، بنعرض اللي منعرفه بس.
            final deliveredAtDate = DateTime.tryParse(d.deliveredAt)?.toLocal();
            final deliveredAt = deliveredAtDate == null
                ? ''
                : toArabicDigits(
                    DateFormat('d MMMM y', 'ar').format(deliveredAtDate),
                  );

            return DeliveryView(
              delivered: d.deliveredAt.isNotEmpty,
              statusTitle: 'الاستلام',
              statusBody: deliveredAt.isNotEmpty
                  ? 'تم الاستلام $deliveredAt'
                  : 'الورشة هي اللي بتسجّل التسليم. أول ما يتسجّل هتشوف تفاصيله '
                        'هنا وتقدر تقيّم التجربة.',
              warrantyRows: <OmranKvLine>[
                if (d.warrantyMonths != null)
                  OmranKvLine(
                    label: 'مدة الضمان',
                    value: '${toArabicDigits('${d.warrantyMonths}')} شهور',
                  ),
                if (warrantyEnd != null)
                  OmranKvLine(
                    label: warrantyActive ? 'سارية لحد' : 'انتهت في',
                    value: _dateAr(warrantyEnd),
                    last: true,
                  ),
              ],
              warrantyNote: 'الضمان بيبدأ من تاريخ الاستلام الموقّع.',
              rating: _rating,
              rated: d.rating != null,
              onRate: (i) => setState(() => _rating = _rating == i ? 0 : i),
              onSubmitRating: _submit,
              ratingComment: AppTextField(
                controller: _review,
                label: 'اكتب تعليقك (اختياري)',
                hint: 'إيه اللي عجبك وإيه اللي ممكن يتحسن',
                maxLines: 3,
              ),
              onComplaint: () => context.push(
                    '/account/complaint?kind=صيانة&request=${widget.requestId}'),
            );
          },
        ),
      ),
    );
  }
}

/// تاريخ من نص الداتابيز، بأرقام عربي. النص الغلط بيرجع فاضي بدل ما يرمي.
String _dateAr(String? iso) {
  final date = DateTime.tryParse(iso ?? '')?.toLocal();
  if (date == null) return '';
  return toArabicDigits(DateFormat('d MMMM y', 'ar').format(date));
}
