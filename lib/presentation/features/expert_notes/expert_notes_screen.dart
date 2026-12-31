import 'package:flutter/material.dart';
import '../../../core/app_failure.dart';
import '../../../widgets/app_loading_bar.dart';
import '../../../widgets/omran_back_button.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error_log.dart';
import '../../../l10n/app_localizations.dart';
import '../../../core/formatters.dart';
import '../../../data/catalog_repository.dart';
import '../../../data/models.dart';
import '../../../data/quote_repository.dart';
import '../../../widgets/app_feedback.dart';
import '../../../data/realtime_db_tick.dart';
import '../../../widgets/omran_dialogs.dart';
import 'expert_notes_view.dart';
import '../../../widgets/app_refresh.dart';

final notesProvider = FutureProvider.autoDispose
    .family<List<({RequestPhoto photo, List<PhotoAnnotation> notes})>, String>((
      ref,
      requestId,
    ) {
            ref.watch(realtimeTickProvider(DbTickKind.orders));
      return ref.watch(quoteRepositoryProvider).fetchAnnotatedPhotos(requestId);
    });

final _signedUrlProvider = FutureProvider.autoDispose.family<String, String>(
  (ref, path) =>
      ref.watch(catalogRepositoryProvider).signedUrl('request-media', path),
);

/// Expert notes on my photos: each photo with its numbered notes under it,
/// numbered pins on the photo itself, and a reply per note.
class ExpertNotesScreen extends ConsumerWidget {
  const ExpertNotesScreen({super.key, required this.requestId});

  final String requestId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notes = ref.watch(notesProvider(requestId));

    return Scaffold(
      appBar: AppBar(
        leading: const Padding(
          padding: EdgeInsetsDirectional.only(start: 12),
          child: OmranBackButton(),
        ),
        leadingWidth: 56,
        toolbarHeight: 48,
        title: Text(AppLocalizations.of(context).expertNotesTitle),
      ),
      body: AppRefresh(
        onRefresh: () =>
            refreshAll(ref, <ProviderOrFamily>[notesProvider(requestId)]),
        child: notes.when(
          loading: () => const AppLoadingBar(),
          error: (e, __) => AppErrorState(
            failure: failureFrom(e, operation: 'load_expert_notes'),
            title: AppLocalizations.of(context).expertNotesLoadError,
            onRetry: () => ref.invalidate(notesProvider(requestId)),
          ),
          data: (items) {
            final groups = <OmranPhotoNotes>[];
            for (var i = 0; i < items.length; i++) {
              final item = items[i];
              final url =
                  ref
                      .watch(_signedUrlProvider(item.photo.storagePath))
                      .valueOrNull ??
                  '';
              groups.add(
                OmranPhotoNotes(
                  index: i + 1,
                  imageUrl: url,
                  notes: [
                    for (var n = 0; n < item.notes.length; n++)
                      OmranExpertNote(
                        id: item.notes[n].id,
                        title: AppLocalizations.of(context).expertNoteNumber(
                          AppFormats.of(
                            AppLocalizations.of(context).localeName,
                          ).digits(n + 1),
                        ),
                        meta: AppLocalizations.of(context).expertRoomPhoto(
                          AppFormats.of(
                            AppLocalizations.of(context).localeName,
                          ).digits(item.photo.roomIndex + 1),
                          AppFormats.of(
                            AppLocalizations.of(context).localeName,
                          ).digits(i + 1),
                        ),
                        body: item.notes[n].text,
                        reply: item.notes[n].reply,
                      ),
                  ],
                  pins: [
                    for (var n = 0; n < item.notes.length; n++)
                      OmranNotePin(
                        number: n + 1,
                        dx: item.notes[n].x,
                        dy: item.notes[n].y,
                      ),
                  ],
                ),
              );
            }
            return ExpertNotesView(
              groups: groups,
              onReply: (group, note) => _replyTo(context, ref, items, note),
            );
          },
        ),
      ),
    );
  }

  /// الرد بيروح على الملاحظة نفسها: photo id + note id.
  Future<void> _replyTo(
    BuildContext context,
    WidgetRef ref,
    List<({RequestPhoto photo, List<PhotoAnnotation> notes})> items,
    OmranExpertNote note,
  ) async {
    RequestPhoto? photo;
    PhotoAnnotation? target;
    for (final item in items) {
      for (final n in item.notes) {
        if (n.id == note.id) {
          photo = item.photo;
          target = n;
        }
      }
    }
    if (photo == null || target == null) return;
    final reply = await showOmranPrompt(
      context,
      title: AppLocalizations.of(context).expertReplyTo(note.title),
      hint: AppLocalizations.of(context).expertReplyHint,
      initial: target.reply ?? '',
      confirmLabel: AppLocalizations.of(context).expertSendReply,
    );
    if (reply == null || reply.isEmpty || !context.mounted) return;
    try {
      await ref
          .read(quoteRepositoryProvider)
          .replyToAnnotation(photo.id, target.id, reply);
      ref.invalidate(notesProvider(requestId));
    } catch (e) {
      logError('expert_notes_screen._replyTo', e);
      if (context.mounted) {
        showOmranToast(
          context,
          failureFrom(e, operation: 'reply_photo_annotation').message,
        );
      }
    }
  }
}
