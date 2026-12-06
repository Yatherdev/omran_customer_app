import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import 'auth_repository.dart';
import 'models.dart';

/// Execution-phase data: production stages/photos (C14/C20), payments (C13),
/// bookings (C11), change requests (C21), delivery + rating (C15).
/// Customers read their own requests' rows; writes are plain inserts the
/// RLS policies scope to the owner.
class ExecutionRepository {
  ExecutionRepository(this._client);

  final SupabaseClient _client;

  String get _uid => _client.auth.currentUser!.id;

  // -- production (C14/C20) ----------------------------------------------

  Future<({List<ProductionStage> stages, List<ProductionPhoto> photos})>
      fetchProduction(String requestId) async {
    final stages = await _client
        .from('production_stages')
        .select()
        .eq('request_id', requestId)
        .order('sort');
    final photos = await _client
        .from('production_photos')
        .select()
        .eq('request_id', requestId)
        .order('sort');
    return (
      stages: [for (final r in stages) ProductionStage.fromJson(r)],
      photos: [for (final r in photos) ProductionPhoto.fromJson(r)],
    );
  }

  // -- payments (C13) ------------------------------------------------------

  Future<List<Payment>> fetchPayments(String requestId) async {
    final rows = await _client
        .from('payments')
        .select()
        .eq('request_id', requestId)
        .order('sort');
    return [for (final r in rows) Payment.fromJson(r)];
  }

  // -- bookings (C11) --------------------------------------------------------

  Future<List<Booking>> fetchBookings(String requestId) async {
    final rows = await _client
        .from('bookings')
        .select()
        .eq('request_id', requestId)
        .order('scheduled_at', ascending: false);
    return [for (final r in rows) Booking.fromJson(r)];
  }

  Future<void> createBooking({
    String? requestId,
    required String kind,
    required DateTime scheduledAt,
    String? note,
  }) =>
      _client.from('bookings').insert({
        'customer_id': _uid,
        'request_id': requestId,
        'kind': kind,
        'scheduled_at': scheduledAt.toUtc().toIso8601String(),
        'note': note,
      });

  // -- change requests (C21) -------------------------------------------------

  Future<List<ChangeRequest>> fetchChangeRequests(String requestId) async {
    final rows = await _client
        .from('change_requests')
        .select()
        .eq('request_id', requestId)
        .order('created_at', ascending: false);
    return [for (final r in rows) ChangeRequest.fromJson(r)];
  }

  /// Uploads a reference photo for a change request to request-media.
  Future<String> uploadChangePhoto(Uint8List bytes) async {
    final path = 'changes/$_uid/${const Uuid().v4()}.jpg';
    await _client.storage.from('request-media').uploadBinary(
          path,
          bytes,
          fileOptions: const FileOptions(contentType: 'image/jpeg'),
        );
    return path;
  }

  Future<void> createChangeRequest({
    required String requestId,
    required String description,
    List<String> photoPaths = const [],
  }) =>
      _client.from('change_requests').insert({
        'customer_id': _uid,
        'request_id': requestId,
        'description': description,
        'photo_paths': photoPaths,
      });

  // -- delivery (C15) ----------------------------------------------------------

  Future<Delivery?> fetchDelivery(String requestId) async {
    final row = await _client
        .from('deliveries')
        .select()
        .eq('request_id', requestId)
        .maybeSingle();
    return row == null ? null : Delivery.fromJson(row);
  }

  /// Creates the delivery record (staff marks delivered; customer confirms
  /// receipt + rates). Upserts on request_id.
  Future<void> submitDelivery({
    required String requestId,
    int? rating,
    String? review,
    String? signaturePath,
  }) async {
    final existing = await fetchDelivery(requestId);
    final row = {
      'customer_id': _uid,
      'request_id': requestId,
      'signature_path': signaturePath,
      'rating': rating,
      'review': review,
    };
    if (existing == null) {
      await _client.from('deliveries').insert(row);
    } else {
      await _client
          .from('deliveries')
          .update({
            'rating': rating,
            'review': review,
            'signature_path': signaturePath ?? existing.signaturePath,
          })
          .eq('id', existing.id);
    }
  }
}

final executionRepositoryProvider = Provider<ExecutionRepository>(
  (ref) => ExecutionRepository(ref.watch(supabaseClientProvider)),
);
