/// بنود عرض السعر وإصداراته.
library;

class QuoteItem {
  const QuoteItem({
    required this.id,
    required this.kind,
    required this.title,
    this.spec = const {},
    this.qty = 1,
    this.unit,
    this.unitPrice = 0,
    this.lineTotal = 0,
    this.availabilityStatus,
    this.feasibilityStatus,
    this.availabilityReason,
    this.feasibilityReason,
    this.sort = 0,
  });

  final String id;
  final String kind;
  final String title;
  final Map<String, dynamic> spec;
  final double qty;
  final String? unit;
  final double unitPrice;
  final double lineTotal;
  final String? availabilityStatus;
  final String? feasibilityStatus;
  final String? availabilityReason;
  final String? feasibilityReason;
  final int sort;
}

class QuoteVersion {
  const QuoteVersion({
    required this.id,
    required this.versionNo,
    required this.status,
    this.validUntil,
    this.paymentTerms,
    this.warrantyTerms,
    this.subtotal = 0,
    this.transport = 0,
    this.installation = 0,
    this.total = 0,
    this.customerResponse,
    this.items = const [],
  });

  final String id;
  final int versionNo;
  final String status;
  final String? validUntil;
  final String? paymentTerms;
  final String? warrantyTerms;
  final double subtotal;
  final double transport;
  final double installation;
  final double total;
  final String? customerResponse;
  final List<QuoteItem> items;
}
