/// الحجوزات: زيارات ومقايس وتسليم وتركيب.
library;

class Booking {
  const Booking({
    required this.id,
    required this.kind,
    required this.scheduledAt,
    required this.status,
    this.note,
  });

  final String id;
  final String kind; // visit | measurement | delivery | installation
  final String scheduledAt;
  final String status; // requested | confirmed | done | cancelled
  final String? note;

  factory Booking.fromJson(Map<String, dynamic> j) => Booking(
        id: j['id'] as String,
        kind: j['kind'] as String? ?? 'visit',
        scheduledAt: j['scheduled_at'] as String? ?? '',
        status: j['status'] as String? ?? 'requested',
        note: j['note'] as String?,
      );
}
