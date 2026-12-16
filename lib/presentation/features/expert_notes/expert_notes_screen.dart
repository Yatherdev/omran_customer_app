import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/pin_math.dart';
import '../../../data/catalog_repository.dart';
import '../../../data/models.dart';
import '../../../data/quote_repository.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/common.dart';
import '../../widgets/feedback.dart';
import '../../widgets/app_image.dart';
import '../../../data/realtime_db_tick.dart';
import '../../../core/error_log.dart';

final _notesProvider = FutureProvider.family<
    List<({RequestPhoto photo, List<PhotoAnnotation> notes})>, String>(
  (ref, requestId) {
    ref.watch(realtimeDbTickProvider);
    return ref.watch(quoteRepositoryProvider).fetchAnnotatedPhotos(requestId);
  },
);

/// C18 Expert notes on my photos [p27]: numbered pins on the customer's
/// photos with the expert's comments; reply per note.
class ExpertNotesScreen extends ConsumerWidget {
  const ExpertNotesScreen({super.key, required this.requestId});

  final String requestId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notes = ref.watch(_notesProvider(requestId));

    return Scaffold(
      appBar: AppBar(title: const Text('ملاحظات الخبير')),
      body: notes.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => AppErrorState(
          title: 'مش قادرين نحمّل الملاحظات',
          onRetry: () => ref.invalidate(_notesProvider(requestId)),
        ),
        data: (items) {
          if (items.isEmpty) {
            return const AppEmptyState(
              title: 'مفيش ملاحظات لسه',
              message: 'لما الخبير يعلّق على صورك هتظهر هنا',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            itemCount: items.length,
            separatorBuilder: (_, __) =>
                const SizedBox(height: AppSpacing.x4),
            itemBuilder: (_, i) => _AnnotatedPhoto(
              photo: items[i].photo,
              notes: items[i].notes,
              requestId: requestId,
            ),
          );
        },
      ),
    );
  }
}

class _AnnotatedPhoto extends ConsumerWidget {
  const _AnnotatedPhoto({
    required this.photo,
    required this.notes,
    required this.requestId,
  });

  final RequestPhoto photo;
  final List<PhotoAnnotation> notes;
  final String requestId;

  Future<void> _reply(
    BuildContext context,
    WidgetRef ref,
    PhotoAnnotation note,
  ) async {
    final controller = TextEditingController(text: note.reply ?? '');
    final reply = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('رد على ملاحظة ${notes.indexOf(note) + 1}'),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: const InputDecoration(hintText: 'اكتب ردك'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('ابعت الرد'),
          ),
        ],
      ),
    );
    if (reply == null || reply.isEmpty || !context.mounted) return;
    try {
      await ref
          .read(quoteRepositoryProvider)
          .replyToAnnotation(photo.id, note.id, reply);
      ref.invalidate(_notesProvider(requestId));
    } catch (e) {
      logError('expert_notes_screen._reply', e);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('حصلت مشكلة، جرّب تاني')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.x3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Photo with numbered pins (positions are 0..1 fractions).
          // الموضع بيتحسب من مقاس الصورة اللي على الشاشة (constraints)،
          // نفس طريقة شاشة المراجعة — مش من رقم ثابت.
          AspectRatio(
            aspectRatio: 4 / 3,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.tile),
              child: LayoutBuilder(
                builder: (context, constraints) => Stack(
                  fit: StackFit.expand,
                  children: [
                    _photoImage(),
                    for (var i = 0; i < notes.length; i++)
                      Positioned(
                        left: pinLeft(
                          notes[i].x,
                          constraints.maxWidth,
                          _pinSize,
                        ),
                        top: pinTop(
                          notes[i].y,
                          constraints.maxHeight,
                          _pinSize,
                        ),
                        child: _Pin(number: i + 1),
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.x3),
          for (var i = 0; i < notes.length; i++) ...[
            _NoteTile(
              number: i + 1,
              note: notes[i],
              onReply: () => _reply(context, ref, notes[i]),
            ),
            if (i < notes.length - 1)
              const SizedBox(height: AppSpacing.x2),
          ],
        ],
      ),
    );
  }

  Widget _photoImage() {
    // Signed URLs need the catalog repository; reuse the same 1h pattern.
    return Consumer(
      builder: (context, ref, _) {
        final url = ref
            .watch(_signedUrlProvider(photo.storagePath))
            .valueOrNull;
        if (url == null) {
          return Container(color: AppColors.oak200);
        }
        return AppImage(url: url);
      },
    );
  }
}

final _signedUrlProvider = FutureProvider.family<String, String>(
  (ref, path) =>
      ref.watch(catalogRepositoryProvider).signedUrl('request-media', path),
);

/// نفس مقاس _Pin، والحساب محتاجه عشان يتوسّط النقطة.
const double _pinSize = 24;

class _Pin extends StatelessWidget {
  const _Pin({required this.number});

  final int number;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 24,
      height: 24,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: AppColors.clay700,
        shape: BoxShape.circle,
      ),
      child: Text('$number',
          style: AppText.tiny.copyWith(color: AppColors.white)),
    );
  }
}

class _NoteTile extends StatelessWidget {
  const _NoteTile({
    required this.number,
    required this.note,
    required this.onReply,
  });

  final int number;
  final PhotoAnnotation note;
  final VoidCallback onReply;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.x2),
      decoration: BoxDecoration(
        color: AppColors.oak100,
        borderRadius: BorderRadius.circular(AppRadius.tile),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _Pin(number: number),
              const SizedBox(width: AppSpacing.x2),
              Expanded(child: Text(note.text, style: AppText.bodyMedium)),
            ],
          ),
          if (note.reply != null) ...[
            const SizedBox(height: AppSpacing.x1),
            Text('ردك: ${note.reply}', style: AppText.caption),
          ],
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              onPressed: onReply,
              child: Text(note.reply == null ? 'رد' : 'تعديل الرد'),
            ),
          ),
        ],
      ),
    );
  }
}
