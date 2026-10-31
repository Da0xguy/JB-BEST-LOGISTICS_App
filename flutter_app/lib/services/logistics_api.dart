import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/shipment.dart';
import 'api_client.dart';

final logisticsApiProvider = Provider<LogisticsApi>((ref) {
  return LogisticsApi(ref.watch(apiClientProvider));
});

class LogisticsApi {
  const LogisticsApi(this._client);

  final ApiClient _client;

  Future<List<Shipment>> shipments() async {
    final response = await _client.request('GET', '/shipments', authenticated: true);
    final body = response.data as Map<String, dynamic>;
    final items = (body['shipments'] as List<dynamic>? ?? const []);
    return items
        .whereType<Map<String, dynamic>>()
        .map(Shipment.fromJson)
        .toList();
  }

  Future<Shipment> track(String trackingId) async {
    final response = await _client.request(
      'GET',
      '/shipments/track/${Uri.encodeComponent(trackingId.trim())}',
    );
    return Shipment.fromJson(response.data['shipment'] as Map<String, dynamic>);
  }

  Future<Map<String, dynamic>> quote(Map<String, dynamic> package) async {
    final response = await _client.request('POST', '/quotes', data: package);
    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<Map<String, dynamic>> bookShipment(Map<String, dynamic> shipment) async {
    final response = await _client.request(
      'POST',
      '/shipments',
      data: shipment,
      authenticated: true,
    );
    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<List<Map<String, dynamic>>> appointments() async {
    final response = await _client.request(
      'GET',
      '/appointments',
      authenticated: true,
    );
    final items = response.data['appointments'] as List<dynamic>? ?? const [];
    return items.whereType<Map<String, dynamic>>().toList();
  }

  Future<Map<String, dynamic>> createAppointment(
    Map<String, dynamic> appointment,
  ) async {
    final response = await _client.request(
      'POST',
      '/appointments',
      data: appointment,
      authenticated: true,
    );
    return Map<String, dynamic>.from(response.data['appointment'] as Map);
  }

  Future<List<Map<String, dynamic>>> jobs() async {
    final response = await _client.request('GET', '/jobs', authenticated: true);
    final items = response.data['jobs'] as List<dynamic>? ?? const [];
    return items.whereType<Map<String, dynamic>>().toList();
  }

  Future<void> updateShipmentStatus(
    String shipmentId,
    String status, {
    String? note,
    String? location,
  }) async {
    await _client.request(
      'PATCH',
      '/shipments/$shipmentId/status',
      data: {'status': status, 'note': note, 'location': location},
      authenticated: true,
    );
  }
}
