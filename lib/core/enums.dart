/// Domain enums mirrored from the SQL contract.
/// Values must match the database exactly.
library;

/// Material availability statuses (exact enum).
enum AvailabilityStatus {
  availableInCatalog('available_in_catalog'),
  availableInStock('available_in_stock'),
  availableFromSupplier('available_from_supplier'),
  pendingVerification('pending_verification'),
  unavailable('unavailable'),
  discontinued('discontinued'),
  alternativeSuggested('alternative_suggested');

  const AvailabilityStatus(this.dbValue);
  final String dbValue;

  /// قيمة مش معروفة للتطبيق (ميجريشن أحدث) بترجع أول حالة بدل ما ترمي.
  static AvailabilityStatus fromDb(String value) => values.firstWhere(
        (e) => e.dbValue == value,
        orElse: () => AvailabilityStatus.pendingVerification,
      );
}

/// Manufacturing feasibility statuses (exact enum).
enum FeasibilityStatus {
  feasible('feasible'),
  feasibleWithConditions('feasible_with_conditions'),
  requiresTechnicalReview('requires_technical_review'),
  requiresDesignModification('requires_design_modification'),
  notFeasibleCurrentCapabilities('not_feasible_current_capabilities'),
  pendingApproval('pending_approval');

  const FeasibilityStatus(this.dbValue);
  final String dbValue;

  static FeasibilityStatus fromDb(String value) => values.firstWhere(
        (e) => e.dbValue == value,
        orElse: () => FeasibilityStatus.pendingApproval,
      );
}

/// Request lifecycle statuses.
enum RequestStatus {
  draft('draft'),
  submitted('submitted'),
  inReview('in_review'),
  awaitingCustomer('awaiting_customer'),
  quoted('quoted'),
  negotiating('negotiating'),
  verificationRequested('verification_requested'),
  awaitingContract('awaiting_contract'),
  contracted('contracted'),
  inProduction('in_production'),
  readyForDelivery('ready_for_delivery'),
  delivered('delivered'),
  closed('closed'),
  cancelled('cancelled'),
  rejected('rejected');

  const RequestStatus(this.dbValue);
  final String dbValue;

  static RequestStatus fromDb(String value) => values.firstWhere(
        (e) => e.dbValue == value,
        orElse: () => RequestStatus.draft,
      );
}

/// Work type chosen on the photo upload screen. Painting requests
/// skip the factory/color steps; 'fabric' catalogs serve upholstery.
enum WorkType {
  counter('counter'),
  upholstery('upholstery'),
  painting('painting');

  const WorkType(this.dbValue);
  final String dbValue;

  static WorkType? fromDb(String? value) {
    if (value == null) return null;
    for (final e in values) {
      if (e.dbValue == value) return e;
    }
    return null;
  }
}

/// Paint quality tiers stored in requests.work_subtype for painting jobs.
/// Falls back to the raw value so legacy free-text subtypes still show.
String paintTierLabel(String? code) => switch (code) {
      'medium' => 'متوسط',
      'premium' => 'أعلى جودة',
      _ => code ?? '',
    };
