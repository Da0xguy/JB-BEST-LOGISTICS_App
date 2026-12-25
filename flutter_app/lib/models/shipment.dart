typedef Json = Map<String, dynamic>;

Json asJson(Object? value) =>
    value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

List<Json> asJsonList(Object? value) => value is List
    ? value.whereType<Map>().map(Map<String, dynamic>.from).toList()
    : const [];

DateTime? asDate(Object? value) =>
    value is String ? DateTime.tryParse(value)?.toUtc() : null;

String asText(Object? value) => value == null ? '' : '$value'.trim();

enum ShipmentStatus {
  booked('booked', 'Booked', 'Waiting for a rider', 0.04),
  assigned('assigned', 'Rider assigned', 'A rider is on the way to collect',
      0.18),
  pickedUp('picked_up', 'Picked up', 'Your package is with the rider', 0.38),
  atWarehouse('at_warehouse', 'At warehouse',
      'Received and waiting for outbound shipping', 0.52),
  inTransit('in_transit', 'In transit', 'On the road to its destination', 0.66),
  outForDelivery('out_for_delivery', 'Out for delivery',
      'Arriving at the door soon', 0.86),
  delivered('delivered', 'Delivered', 'Package delivered', 1),
  exception('exception', 'Needs attention',
      'Something held this up. Contact support for help', 0.5),
  cancelled('cancelled', 'Cancelled', 'This shipment was cancelled', 0);

  const ShipmentStatus(this.wire, this.label, this.summary, this.progress);

  /// Value used by the API.
  final String wire;
  final String label;
  final String summary;
  final double progress;

  bool get isClosed => this == delivered || this == cancelled;
  bool get isProblem => this == exception || this == cancelled;

  /// Next step a rider can take, following the website's rider flow.
  ShipmentStatus? get riderNext => switch (this) {
        assigned => pickedUp,
        pickedUp => inTransit,
        inTransit => outForDelivery,
        outForDelivery => delivered,
        _ => null,
      };

  static ShipmentStatus parse(Object? value) =>
      values.firstWhere((status) => status.wire == value,
          orElse: () => booked);
}

class Address {
  const Address({
    this.name = '',
    this.phone = '',
    this.email = '',
    this.street = '',
    this.suite = '',
    this.city = '',
    this.state = '',
    this.postalCode = '',
    this.country = '',
    this.point,
  });

  final String name;
  final String phone;
  final String email;
  final String street;
  final String suite;
  final String city;
  final String state;
  final String postalCode;
  final String country;

  /// `[longitude, latitude]`
  final List<double>? point;

  bool get isEmpty => street.isEmpty;

  String get cityState =>
      [city, state].where((part) => part.isNotEmpty).join(', ');

  String get oneLine => [
        street,
        suite,
        city,
        [state, postalCode].where((part) => part.isNotEmpty).join(' '),
      ].where((part) => part.isNotEmpty).join(', ');

  factory Address.fromJson(Json json) {
    final raw = asJson(json['location'])['coordinates'];
    return Address(
      name: asText(json['name']),
      phone: asText(json['phone']),
      email: asText(json['email']),
      street: asText(json['street']),
      suite: asText(json['suite']),
      city: asText(json['city']),
      state: asText(json['state']),
      postalCode: asText(json['postalCode']),
      country: asText(json['country']),
      point: raw is List && raw.length == 2 && raw.every((v) => v is num)
          ? [for (final v in raw) (v as num).toDouble()]
          : null,
    );
  }

  Json toJson() => {
        'name': name,
        'phone': phone,
        if (email.isNotEmpty) 'email': email,
        'street': street,
        if (suite.isNotEmpty) 'suite': suite,
        'city': city,
        'state': state,
        'postalCode': postalCode,
        'country': country,
      };
}

class ShipmentEvent {
  const ShipmentEvent(this.status, this.note, this.at);

  final ShipmentStatus status;
  final String note;
  final DateTime? at;
}

class Shipment {
  const Shipment({
    required this.id,
    required this.trackingId,
    required this.status,
    required this.sender,
    required this.receiver,
    required this.weightKg,
    required this.quantity,
    required this.dimensions,
    required this.events,
    this.riderName,
    this.riderPhone,
    this.windowStart,
    this.windowEnd,
    this.paymentStatus = 'unpaid',
    this.createdAt,
    this.deliveredAt,
  });

  final String id;
  final String trackingId;
  final ShipmentStatus status;
  final Address sender;
  final Address receiver;
  final double weightKg;
  final int quantity;
  final String dimensions;

  /// Newest first.
  final List<ShipmentEvent> events;
  final String? riderName;
  final String? riderPhone;
  final DateTime? windowStart;
  final DateTime? windowEnd;
  final String paymentStatus;
  final DateTime? createdAt;
  final DateTime? deliveredAt;

  double get weightLbs => weightKg * 2.20462;

  bool get isInternational =>
      sender.country.isNotEmpty &&
      receiver.country.isNotEmpty &&
      sender.country.toLowerCase() != receiver.country.toLowerCase();

  factory Shipment.fromJson(Json json) {
    final package = asJson(json['package']);
    final window = asJson(json['appointmentWindow']);
    final rider = asJson(json['assignedRiderId']);
    final history = asJsonList(json['tracking_history']);
    final events = [
      for (final event
          in history.isNotEmpty ? history : asJsonList(json['events']))
        ShipmentEvent(ShipmentStatus.parse(event['status']),
            asText(event['note']), asDate(event['createdAt'])),
    ]..sort((a, b) => (b.at ?? DateTime(0)).compareTo(a.at ?? DateTime(0)));
    String size(Object? value) {
      final number = value is num ? value : 0;
      return number % 1 == 0 ? '${number.toInt()}' : number.toStringAsFixed(1);
    }

    return Shipment(
      id: asText(json['_id'] ?? json['id']),
      trackingId: asText(json['trackingId']),
      status: ShipmentStatus.parse(json['status']),
      sender: Address.fromJson(asJson(json['sender'])),
      receiver: Address.fromJson(asJson(json['receiver'])),
      weightKg: (package['weight'] as num?)?.toDouble() ?? 0,
      quantity: (package['quantity'] as num?)?.toInt() ?? 1,
      dimensions:
          '${size(package['length'])} × ${size(package['width'])} × ${size(package['height'])} ${package['unit'] ?? 'in'}',
      events: events,
      riderName: rider['name'] as String?,
      riderPhone: rider['phone'] as String?,
      windowStart: asDate(window['start']),
      windowEnd: asDate(window['end']),
      paymentStatus: asText(json['paymentStatus'] ?? 'unpaid'),
      createdAt: asDate(json['createdAt']),
      deliveredAt: asDate(json['deliveredAt']),
    );
  }
}
