import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../data/quote_repository.dart';
import '../../../widgets/feedback.dart';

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
      final quote = await ref
          .read(quoteRepositoryProvider)
          .fetchQuoteForRequest(widget.requestId);
      final id = quote?.version.id;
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
      appBar: AppBar(title: const Text('عرض السعر')),
      body: Center(
        child: _error == null
            ? const CircularProgressIndicator()
            : AppErrorState(
                title: 'العرض مش متاح دلوقتي',
                onRetry: () {
                  setState(() => _error = null);
                  _resolve();
                },
              ),
      ),
    );
  }
}
