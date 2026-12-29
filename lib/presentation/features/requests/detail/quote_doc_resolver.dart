import 'package:flutter/material.dart';
import '../../../../widgets/omran_back_button.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../data/quote_repository.dart';
import '../../../../widgets/app_feedback.dart';
import '../../quote/quote_history.dart';
import '../../../../core/screen_labels.dart';
import '../../../../l10n/app_localizations.dart';

/// Resolves the current quote version for a request and forwards to the
/// quote document. Used as a fallback when the detail extras lookup has
/// not produced a version id yet.
class QuoteDocResolver extends ConsumerStatefulWidget {
  const QuoteDocResolver({super.key, required this.requestId});

  final String requestId;

  @override
  ConsumerState<QuoteDocResolver> createState() => _QuoteDocResolverState();
}

class _QuoteDocResolverState extends ConsumerState<QuoteDocResolver> {
  Object? _error;

  @override
  void initState() {
    super.initState();
    _resolve();
  }

  Future<void> _resolve() async {
    try {
      // أكتر من عرض = قايمة العروض، عرض واحد = العرض على طول.
      final rows = offersOf(
        await ref.read(quoteHistoryProvider(widget.requestId).future),
      );
      if (!mounted) return;
      if (rows.length > 1) {
        context.pushReplacement('/request/${widget.requestId}/quotes');
        return;
      }
      final quote = await ref
          .read(quoteRepositoryProvider)
          .fetchQuoteForRequest(widget.requestId);
      final id = rows.isNotEmpty ? rows.first.versionId : quote?.version.id;
      if (!mounted) return;
      if (id == null) {
        setState(() => _error = StateError('no quote'));
      } else {
        context.pushReplacement('/quote/$id');
      }
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const Padding(
          padding: EdgeInsetsDirectional.only(start: 12),
          child: OmranBackButton(),
        ),
        leadingWidth: 56,
        toolbarHeight: 48,title: Text(AppLocalizations.of(context).quote)),
      body: Center(
        child: _error == null
            ? const CircularProgressIndicator()
            : AppErrorState(
                title: quoteUnavailableTitle(AppLocalizations.of(context)),
                onRetry: () {
                  setState(() => _error = null);
                  _resolve();
                },
              ),
      ),
    );
  }
}
