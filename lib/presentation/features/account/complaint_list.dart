part of 'complaint_screen.dart';

/// My complaints list with status + confirm/reopen for resolved ones.
class _MyComplaints extends ConsumerStatefulWidget {
  const _MyComplaints({super.key});

  @override
  ConsumerState<_MyComplaints> createState() => _MyComplaintsState();
}

class _MyComplaintsState extends ConsumerState<_MyComplaints> {
  List<Map<String, dynamic>>? _rows;
  String? _error;
  String? _busyId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// بتتنادى من الشاشة بعد الإرسال — القايمة تتحدّث من غير ما تتقفل.
  Future<void> reload() => _load();

  Future<void> _load() async {
    try {
      final rows = await ref
          .read(accountRepositoryProvider)
          .fetchMyComplaints();
      if (mounted) {
        setState(() {
          _rows = rows;
          _error = null;
        });
      }
    } catch (e) {
      logError('complaint_screen._load', e);
      if (mounted) {
        setState(
          () => _error = failureFrom(e, operation: 'my_complaints').message,
        );
      }
    }
  }

  Future<void> _respond(String id, bool confirm) async {
    setState(() => _busyId = id);
    try {
      await ref.read(accountRepositoryProvider).respondToComplaint(id, confirm);
      await _load();
    } catch (e) {
      logError('complaint_screen._respond', e);
      if (mounted) {
        final failure = failureFrom(e, operation: 'respond_to_complaint');
        showOmranToast(
          context,
          failure.message,
          tone: OmranDialogTone.danger,
          actionLabel:
              failure.retryable ? AppLocalizations.of(context).retry : null,
          onAction: failure.retryable ? () => _respond(id, confirm) : null,
        );
      }
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  static String _statusLabel(AppLocalizations l10n, Object? status) =>
      switch (status) {
        'open' => l10n.complaintOpen,
        'in_progress' => l10n.complaintInProgress,
        'resolved' => l10n.complaintResolvedConfirm,
        'closed' => l10n.complaintClosed,
        _ => '',
      };

  @override
  Widget build(BuildContext context) {
    final rows = _rows;
    if (_error != null) {
      return AppErrorState(title: _error!, onRetry: _load);
    }
    if (rows == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (rows.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppLocalizations.of(context).complaintsTitle,
          style: AppText.of(
            context,
          ).sectionTitle.copyWith(color: AppColors.heading),
        ),
        const SizedBox(height: AppSpace.x2),
        for (final c in rows)
          AccountCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${c['ticket_no'] ?? ''} — ${c['kind'] ?? ''}',
                        style: AppText.of(
                          context,
                        ).body.copyWith(color: AppColors.body),
                      ),
                    ),
                    Text(
                      _statusLabel(AppLocalizations.of(context), c['status'])
                          .isEmpty
                      ? (c['status'] as String? ?? '')
                      : _statusLabel(
                          AppLocalizations.of(context), c['status']),
                      style: AppText.of(context).caption
                          .copyWith(color: AppColors.muted)
                          .copyWith(
                            color: c['status'] == 'resolved'
                                ? AppColors.warning
                                : AppColors.muted,
                          ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.s4),
                Text(
                  c['description'] as String? ?? '',
                  style: AppText.of(
                    context,
                  ).caption.copyWith(color: AppColors.muted),
                  maxLines: 2,
                ),
                if ((c['staff_note'] as String?)?.isNotEmpty ?? false) ...[
                  const SizedBox(height: AppSpace.s6),
                  Text(
                    AppLocalizations.of(context)
                        .complaintTeamReply('${c['staff_note']}'),
                    style: AppText.of(context).caption
                        .copyWith(color: AppColors.muted)
                        .copyWith(color: AppColors.accent),
                  ),
                ],
                if (c['status'] == 'resolved') ...[
                  const SizedBox(height: AppSpace.x2),
                  Row(
                    children: [
                      Expanded(
                        child: AppButton(
                          label:
                              AppLocalizations.of(context).complaintResolvedClose,
                          loading: _busyId == c['id'],
                          onPressed: () => _respond(c['id'] as String, true),
                        ),
                      ),
                      const SizedBox(width: AppSpace.s8),
                      Expanded(
                        child: AppButtonSecondary(
                          label:
                              AppLocalizations.of(context).complaintStillAnIssue,
                          onPressed: _busyId == c['id']
                              ? null
                              : () => _respond(c['id'] as String, false),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}
