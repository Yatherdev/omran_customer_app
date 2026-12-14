import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../data/catalog_repository.dart';
import '../../../../data/chat_repository.dart';
import '../../../../data/journey_repository.dart';
import '../../../../data/models.dart';
import '../../../../data/quote_repository.dart';
import '../../../../data/request_repository.dart';
import '../../../../data/realtime_db_tick.dart';
import '../../../../core/error_log.dart';

/// Providers for the request detail screen. Kept in one file so the screen
/// and its widgets share the same fetch/invalidation surface.

final requestDetailProvider =
    FutureProvider.family<Map<String, dynamic>?, String>(
  (ref, requestId) {
    ref.watch(realtimeDbTickProvider);
    return ref.watch(requestRepositoryProvider).fetchRequest(requestId);
  },
);

/// Reference photos for the request, with signed display URLs.
final requestPhotosProvider = FutureProvider.family<
    List<({RequestPhoto photo, String url})>, String>(
  (ref, requestId) async {
    ref.watch(realtimeDbTickProvider);
    final repo = ref.watch(requestRepositoryProvider);
    final catalog = ref.watch(catalogRepositoryProvider);
    final photos = await repo.fetchPhotos(requestId);
    final out = <({RequestPhoto photo, String url})>[];
    for (final p in photos) {
      if (p.kind == 'expert_request') continue;
      try {
        final url = await catalog.signedUrl('request-media', p.storagePath);
        out.add((photo: p, url: url));
      } catch (e) {
        logError('detail_data.requestPhotosProvider', e);
        // Skip photos whose URL cannot be signed.
      }
    }
    return out;
  },
);

/// Quote + contract presence for the action buttons and journey timeline.
typedef RequestExtras = ({
  bool hasQuote,
  String? quoteVersionId,
  String? contractStatus,
  String? conversationId,
});

final requestExtrasProvider =
    FutureProvider.family<RequestExtras, String>(
  (ref, requestId) async {
    ref.watch(realtimeDbTickProvider);
    final repo = ref.watch(quoteRepositoryProvider);
    final chat = ref.watch(chatRepositoryProvider);
    // Each lookup is isolated: one failing source must not blank the rest.
    ({QuoteVersion version, String status})? quote;
    bool hasContract = false;
    String? convId;
    try {
      quote = await repo.fetchQuoteForRequest(requestId);
    } catch (e) {
      logError('detail_data.requestExtrasProvider', e);
}
    try {
      final data =
          await ref.watch(journeyRepositoryProvider).contract(requestId);
      hasContract = data['contract'] != null;
    } catch (e) {
      logError('detail_data.requestExtrasProvider', e);
}
    try {
      convId = await chat.openRequestChat(requestId);
    } catch (e) {
      logError('detail_data.requestExtrasProvider', e);
}
    return (
      hasQuote: quote != null && quote.version.status != 'draft',
      quoteVersionId: quote?.version.id,
      contractStatus: hasContract ? 'issued' : null,
      conversationId: convId,
    );
  },
);
