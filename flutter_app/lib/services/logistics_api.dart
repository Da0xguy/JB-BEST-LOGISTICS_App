import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/shipment.dart';
import 'auth_service.dart';
import 'api_client.dart';

final logisticsApiProvider = Provider<LogisticsApi>((ref) {
  return LogisticsApi(ref.watch(apiClientProvider));
});

class LogisticsApi {
  const LogisticsApi(this._client);

  final ApiClient _client;

  Future<List<Shipment>> shipments() async {
    if (demoMode) return _demoShipments;
    final response =
        await _client.request('GET', '/shipments', authenticated: true);
    final body = response.data as Map<String, dynamic>;
    final items = (body['shipments'] as List<dynamic>? ?? const []);
    return items
        .whereType<Map<String, dynamic>>()
        .map(Shipment.fromJson)
        .toList();
  }

  Future<Shipment> track(String trackingId) async {
    if (demoMode) {
      return _demoShipments.firstWhere(
        (shipment) => shipment.trackingNumber == trackingId.trim(),
        orElse: () => _demoShipments.first,
      );
    }
    final response = await _client.request(
      'GET',
      '/shipments/track/${Uri.encodeComponent(trackingId.trim())}',
    );
    return Shipment.fromJson(response.data['shipment'] as Map<String, dynamic>);
  }

  Future<Map<String, dynamic>> quote(Map<String, dynamic> package) async {
    if (demoMode) {
      final weight = double.tryParse('${package['weight'] ?? 1}') ?? 1;
      final base = 18 + (weight * 2.5);
      return {
        'quotes': [
          {'carrier': 'fedex', 'serviceLevel': 'FedEx Ground', 'amount': base},
          {
            'carrier': 'ups',
            'serviceLevel': 'UPS 2nd Day Air',
            'amount': base + 9
          },
          {
            'carrier': 'usps',
            'serviceLevel': 'USPS Priority',
            'amount': base - 3
          },
          {
            'carrier': 'jb_freight',
            'serviceLevel': 'JB Freight Economy',
            'amount': base - 5
          },
        ],
      };
    }
    final response = await _client.request('POST', '/quotes', data: package);
    final quote = Map<String, dynamic>.from(response.data as Map);
    final total = (quote['total'] as num?)?.toDouble() ?? 0;
    return {
      ...quote,
      'quotes': [
        {
          'carrier': 'jb_freight',
          'serviceLevel': 'JB Freight',
          'amount': total
        },
      ],
    };
  }

  Future<Map<String, dynamic>> bookShipment(
      Map<String, dynamic> shipment) async {
    if (demoMode) {
      final trackingNumber =
          'JB-DEMO-${DateTime.now().millisecondsSinceEpoch % 100000}';
      return {
        'shipment': {
          ...shipment,
          'id': 'demo-shipment',
          'trackingId': trackingNumber,
          'status': 'booked',
        },
        'trackingId': trackingNumber,
        'quote': {
          'total': shipment['total'],
          'currency': 'USD',
        },
      };
    }
    final response = await _client.request(
      'POST',
      '/shipments',
      data: shipment,
      authenticated: true,
    );
    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<List<Map<String, dynamic>>> appointments() async {
    if (demoMode) {
      return [
        {
          'id': 'demo-appointment',
          'serviceType': 'notary',
          'serviceName': 'Georgia Notary Public',
          'date': 'Today',
          'time': '3:30 PM',
          'status': 'confirmed',
        },
      ];
    }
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
    if (demoMode) {
      return {'id': 'demo-appointment', ...appointment, 'status': 'confirmed'};
    }
    final response = await _client.request(
      'POST',
      '/appointments',
      data: appointment,
      authenticated: true,
    );
    return Map<String, dynamic>.from(response.data['appointment'] as Map);
  }

  Future<List<Map<String, dynamic>>> jobs() async {
    if (demoMode) {
      return [
        {
          'id': 'demo-job',
          'trackingNumber': 'JB-DEMO-001',
          'status': 'assigned',
          'pickup': 'Atlanta, GA',
          'dropoff': 'Augusta, GA',
        },
      ];
    }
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
    if (demoMode) return;
    await _client.request(
      'PATCH',
      '/shipments/$shipmentId/status',
      data: {'status': status, 'note': note, 'location': location},
      authenticated: true,
    );
  }

  static final _demoShipments = [
    Shipment(
      id: 'demo-shipment',
      trackingNumber: 'JB-DEMO-001',
      carrier: Carrier.fedex,
      serviceLevel: 'FedEx Ground',
      senderName: 'Ayobami Oketona',
      senderCity: 'Atlanta',
      recipientName: 'Demo Recipient',
      recipientCity: 'Augusta',
      recipientAddress: '100 Demo Street',
      weightLbs: 4,
      packageType: 'box',
      currentStatus: ShipmentStatus.out_for_delivery,
      currentLocation: GeoCoordinate(
        latitude: 33.749,
        longitude: -84.388,
        city: 'Atlanta',
        state: 'GA',
        country: 'USA',
      ),
      estimatedDelivery: 'Today by 4:30 PM',
      trackingLogs: [],
      totalAmount: 25.50,
    ),
  ];
}
