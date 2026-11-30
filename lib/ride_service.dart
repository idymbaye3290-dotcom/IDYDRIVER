import 'package:supabase_flutter/supabase_flutter.dart';

/// Demande de course telle que stockée dans `ride_requests`.
class RideRequest {
  RideRequest({
    required this.id,
    required this.status,
    required this.pickup,
    required this.destination,
    required this.minutes,
    required this.km,
    required this.rideType,
    required this.price,
    required this.clientName,
    required this.clientRating,
    required this.createdAt,
  });

  factory RideRequest.fromMap(Map<String, dynamic> m) => RideRequest(
        id: m['id'] as String,
        status: m['status'] as String,
        pickup: (m['pickup_name'] as String?) ?? 'Position du client',
        destination: m['destination_name'] as String,
        minutes: (m['dest_minutes'] as num).toInt(),
        km: (m['dest_km'] as num).toInt(),
        rideType: m['ride_type'] as String,
        price: (m['price'] as num).toInt(),
        clientName: (m['client_name'] as String?) ?? 'Client',
        clientRating: (m['client_rating'] as num?)?.toDouble() ?? 5.0,
        createdAt: DateTime.parse(m['created_at'] as String),
      );

  final String id;
  final String status;
  final String pickup;
  final String destination;
  final int minutes;
  final int km;
  final String rideType;
  final int price;
  final String clientName;
  final double clientRating;
  final DateTime createdAt;
}

/// Accès à la table `ride_requests` (seule partie « réelle » de l'app).
class RideService {
  static SupabaseClient get _db => Supabase.instance.client;

  /// Flux des demandes en attente (récentes : moins de 65 secondes).
  /// On écoute toute la table et on filtre côté app : un filtre serveur sur
  /// `status` ne signale pas toujours les lignes qui cessent d'être « pending ».
  static Stream<List<RideRequest>> watchPending() {
    return _db
        .from('ride_requests')
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: false)
        .limit(20)
        .map((rows) {
      final cutoff = DateTime.now().toUtc().subtract(const Duration(seconds: 65));
      return rows
          .map(RideRequest.fromMap)
          .where((r) => r.status == 'pending' && r.createdAt.isAfter(cutoff))
          .toList();
    });
  }

  /// Suit une demande précise (pour détecter une annulation du client).
  static Stream<RideRequest?> watchOne(String id) {
    return _db
        .from('ride_requests')
        .stream(primaryKey: ['id'])
        .eq('id', id)
        .map((rows) => rows.isEmpty ? null : RideRequest.fromMap(rows.first));
  }

  /// Accepte une demande. Renvoie false si un autre chauffeur l'a prise avant
  /// (ou si le client l'a annulée) : la mise à jour ne s'applique qu'à `pending`.
  static Future<bool> accept(String id, String driverName) async {
    final rows = await _db
        .from('ride_requests')
        .update({
          'status': 'accepted',
          'driver_name': driverName,
          'accepted_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', id)
        .eq('status', 'pending')
        .select('id');
    return rows.isNotEmpty;
  }

  /// Met à jour le statut : arrived / started / completed / cancelled.
  static Future<void> setStatus(String id, String status) async {
    await _db.from('ride_requests').update({'status': status}).eq('id', id);
  }
}
