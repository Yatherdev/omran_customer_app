import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/realtime.dart';

/// Subscribes to realtime changes on [specs] while [child] is on screen and
/// calls [onEvent] (e.g. `ref.invalidate(provider)`) on every change.
///
/// [specs] entries are `(table, filterColumn, filterValue)` — pass nulls for
/// an unfiltered subscription.
class LiveRefresh extends ConsumerStatefulWidget {
  const LiveRefresh({
    super.key,
    required this.specs,
    required this.onEvent,
    required this.child,
  });

  final List<(String, String?, String?)> specs;
  final VoidCallback onEvent;
  final Widget child;

  @override
  ConsumerState<LiveRefresh> createState() => _LiveRefreshState();
}

class _LiveRefreshState extends ConsumerState<LiveRefresh> {
  final List<void Function()> _unsubs = [];

  @override
  void initState() {
    super.initState();
    for (final (table, col, val) in widget.specs) {
      _unsubs.add(subscribeTable(table,
          (_) => widget.onEvent(),
          filterColumn: col, filterValue: val));
    }
  }

  @override
  void dispose() {
    for (final u in _unsubs) {
      u();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
