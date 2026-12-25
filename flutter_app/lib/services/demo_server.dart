import 'dart:math';

import '../models/shipment.dart';
import 'api_client.dart' show ApiException;

/// An in-memory stand-in for the API, returning the same JSON shapes so demo
/// mode and tests exercise the real parsing and flows.
///
/// The role comes from the email: `rider@…`, `staff@…` and `admin@…` open
/// those workspaces, anything else signs in as a customer.
class DemoServer {
  DemoServer({this.delay = const Duration(milliseconds: 350)});

  final Duration delay;
  final _random = Random(7);
  bool _riderOnline = false;
  bool _autoDispatch = true;
  bool _offerOpen = true;
  DateTime? _offerExpires;
  Json? _signedIn;
  int _nextId = 100;

  static DateTime get _now => DateTime.now().toUtc();
  static String _ago({int days = 0, int hours = 0, int minutes = 0}) => _now
      .subtract(Duration(days: days, hours: hours, minutes: minutes))
      .toIso8601String();
  static String _day(int offset) =>
      _now.add(Duration(days: offset)).toIso8601String().substring(0, 10);

  static Json _party(String name, String street, String city, String zip) => {
        'name': name,
        'phone': '(404) 555-0142',
        'street': street,
        'city': city,
        'state': 'GA',
        'postalCode': zip,
        'country': 'USA',
      };

  static Json _shipment(
    String id,
    String tracking,
    String status,
    Json sender,
    Json receiver,
    List<(String, String, String)> events, {
    double weight = 5.4,
    bool rider = true,
    String payment = 'unpaid',
  }) =>
      {
        '_id': id,
        'trackingId': tracking,
        'status': status,
        'sender': sender,
        'receiver': receiver,
        'package': {
          'length': 14,
          'width': 10,
          'height': 8,
          'quantity': 1,
          'weight': weight,
          'unit': 'in',
        },
        'carrier': 'jb_freight',
        'deliveryOption': 'standard',
        'transport': 'road',
        'paymentStatus': payment,
        'appointmentWindow': {
          'start': _ago(hours: 3),
          'end': _ago(hours: -1),
          'slot': '12:00 - 16:00',
        },
        if (rider)
          'assignedRiderId': {
            'name': 'Marcus Bell',
            'phone': '(404) 555-0117',
          },
        'tracking_history': [
          for (final (state, note, at) in events)
            {'status': state, 'note': note, 'createdAt': at},
        ],
        'createdAt': events.first.$3,
      };

  late final List<Json> _shipments = [
    _shipment(
      's1',
      'JB7K2M9QXW4T8RLA5C3N',
      'out_for_delivery',
      _party('Dana Whitfield', '3500 Lenox Rd NE', 'Atlanta', '30326'),
      _party('Coastal Prints', '218 W Broughton St', 'Savannah', '31401'),
      [
        ('booked', 'Shipment booking created', _ago(days: 1, hours: 2)),
        ('assigned', 'Pickup accepted by rider', _ago(days: 1, hours: 1)),
        ('picked_up', 'Status updated to picked_up', _ago(hours: 7)),
        ('in_transit', 'Status updated to in_transit', _ago(hours: 5)),
        (
          'out_for_delivery',
          'Status updated to out_for_delivery',
          _ago(minutes: 38)
        ),
      ],
    ),
    _shipment(
      's2',
      'JBH4P8ZC2VY6N1KD9WQE',
      'booked',
      _party('Dana Whitfield', '3500 Lenox Rd NE', 'Atlanta', '30326'),
      _party('Theo Grant', '1420 Monte Sano Ave', 'Augusta', '30904'),
      [('booked', 'Shipment booking created', _ago(minutes: 24))],
      rider: false,
      weight: 11.3,
    ),
    _shipment(
      's3',
      'JBX5T1RG7MB3J8FS6UPL',
      'delivered',
      _party('Dana Whitfield', '3500 Lenox Rd NE', 'Atlanta', '30326'),
      _party('Maya Osei', '55 Sycamore St', 'Decatur', '30030'),
      [
        ('booked', 'Shipment booking created', _ago(days: 6, hours: 5)),
        ('assigned', 'Pickup accepted by rider', _ago(days: 6, hours: 4)),
        ('picked_up', 'Status updated to picked_up', _ago(days: 6, hours: 2)),
        ('in_transit', 'Status updated to in_transit', _ago(days: 6, hours: 1)),
        ('delivered', 'Left with recipient', _ago(days: 5, hours: 22)),
      ],
      payment: 'paid',
      weight: 1.8,
    ),
  ];

  late final Json _offerShipment = _shipment(
    's9',
    'JBN8D3LV5KQ2X7YA4ZTM',
    'booked',
    _party('Peach Street Florist', '1080 Peachtree St NE', 'Atlanta', '30309'),
    _party('Rowan Ellis', '12 Church St', 'Marietta', '30060'),
    [('booked', 'Shipment booking created', _ago(minutes: 3))],
    rider: false,
    weight: 3.6,
  );

  final List<Json> _appointments = [
    {
      'id': 'a1',
      'serviceType': 'notary_public',
      'appointmentDate': _day(2),
      'timeSlot': '10:00 AM',
      'status': 'confirmed',
      'customerName': 'Dana Whitfield',
      'customerPhone': '(404) 555-0142',
      'notes': 'Document type: Vehicle title',
    },
    {
      'id': 'a2',
      'serviceType': 'passport_photos',
      'appointmentDate': _day(-12),
      'timeSlot': '03:00 PM',
      'status': 'completed',
      'customerName': 'Dana Whitfield',
      'customerPhone': '(404) 555-0142',
    },
  ];

  final List<Json> _mailboxes = [
    {
      'id': 'm1',
      'mailboxNumber': 'JB-204',
      'plan': 'business',
      'companyName': 'Whitfield Studio LLC',
      'keyFobId': 'FOB-1182',
      'renewalDate': _day(148),
      'status': 'active',
      'packagesHeld': 2,
      'customer': {'name': 'Dana Whitfield', 'email': 'dana@example.com'},
    },
  ];

  late final List<Json> _team = [
    _member('u1', 'Marcus Bell', 'rider', online: true, busy: true),
    _member('u2', 'Imani Cole', 'rider', online: true),
    _member('u3', 'Luis Ortega', 'rider'),
    _member('u4', 'Priya Nair', 'warehouse'),
    _member('u5', 'Store Admin', 'admin'),
  ];

  static Json _member(String id, String name, String role,
          {bool online = false, bool busy = false}) =>
      {
        'id': id,
        'name': name,
        'email': '${name.toLowerCase().replaceAll(' ', '.')}@example.com',
        'role': role,
        'status': 'active',
        'mustChangePassword': false,
        if (role == 'rider')
          'riderAvailability': {'isActive': online, 'isAssigned': busy},
      };

  Json _profile = {
    'name': 'Dana Whitfield',
    'email': 'dana@example.com',
    'phone': '(404) 555-0142',
    'address': {
      'street': '3500 Lenox Rd NE',
      'suite': 'Suite 1500',
      'city': 'Atlanta',
      'state': 'GA',
      'postalCode': '30326',
      'country': 'USA',
    },
  };

  Never _fail(int status, String message) =>
      throw ApiException(message, status);

  Json _find(String id) => _shipments.firstWhere(
        (item) => item['_id'] == id,
        orElse: () => _fail(404, 'Shipment not found'),
      );

  void _move(Json shipment, String status, String note) {
    shipment['status'] = status;
    (shipment['tracking_history'] as List)
        .add({'status': status, 'note': note, 'createdAt': _ago()});
  }

  Json _user(String email, [String? name]) {
    final role = switch (email.split('@').first) {
      'rider' => 'rider',
      'staff' => 'warehouse',
      'admin' => 'admin',
      _ => 'customer',
    };
    return {
      'id': 'demo-$role',
      'email': email,
      'name': name ??
          switch (role) {
            'rider' => 'Marcus Bell',
            'warehouse' => 'Priya Nair',
            'admin' => 'Store Admin',
            _ => _profile['name'],
          },
      'phone': role == 'customer' ? _profile['phone'] : '(404) 555-0117',
      'role': role,
      'mustChangePassword': false,
    };
  }

  Future<Json> handle(
      String method, String path, Json body, String? token) async {
    await Future<void>.delayed(delay);
    final parts = path.split('/').where((part) => part.isNotEmpty).toList();

    switch ((method, parts)) {
      case ('POST', ['auth', 'login']):
        _signedIn = _user(asText(body['email']).toLowerCase());
        return {'token': 'demo', 'user': _signedIn};
      case ('POST', ['auth', 'register']):
        _profile = {
          ..._profile,
          'name': body['name'],
          'email': body['email'],
        };
        return {'message': 'sent'};
      case ('POST', ['auth', 'register', 'verify']):
        _signedIn = _user(asText(body['email']), asText(_profile['name']));
        return {'token': 'demo', 'user': _signedIn};
      case ('POST', ['auth', 'forgot-password' || 'reset-password']):
        return {'message': 'ok'};
      case ('GET', ['auth', 'me']):
        return {'user': _signedIn};
      case ('GET', ['shipments', 'track', final id]):
        return {
          'shipment': [..._shipments, _offerShipment].firstWhere(
            (item) => item['trackingId'] == id,
            orElse: () => _fail(404, 'Tracking ID not found'),
          ),
        };
      case ('POST', ['v1', 'shipments', 'book']):
        const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
        final tracking = List.generate(
            20, (_) => alphabet[_random.nextInt(alphabet.length)]).join();
        _shipments.insert(0, {
          ...body,
          '_id': 's${_nextId++}',
          'trackingId': tracking,
          'status': 'booked',
          'paymentStatus': 'unpaid',
          'createdAt': _ago(),
          'tracking_history': [
            {
              'status': 'booked',
              'note': 'Shipment booking created',
              'createdAt': _ago(),
            },
          ],
        });
        return {'trackingNumber': tracking};
      case ('POST', ['appointments']):
        final appointment = {
          'id': 'a${_nextId++}',
          'status': 'confirmed',
          ...body,
        };
        _appointments.insert(0, appointment);
        return {'appointment': appointment};
    }

    if (token == null) _fail(401, 'Authentication required');

    switch ((method, parts)) {
      case ('GET', ['shipments']):
        return {'shipments': _shipments};
      case ('PATCH', ['shipments', final id, 'status']):
        _move(_find(id), asText(body['status']),
            asText(body['note'] ?? 'Status updated to ${body['status']}'));
        return {};
      case ('POST', ['shipments', final id, 'assign-rider']):
        final rider =
            _team.firstWhere((member) => member['id'] == body['riderId']);
        final shipment = _find(id);
        shipment['assignedRiderId'] = {'name': rider['name']};
        rider['riderAvailability'] = {'isActive': true, 'isAssigned': true};
        _move(shipment, 'assigned', 'Pickup assigned to rider');
        return {};
      case ('GET', ['appointments']):
        return {'appointments': _appointments};
      case ('GET', ['notifications']):
        return {
          'notifications': [
            {
              'title': 'Shipment update',
              'body':
                  'Shipment JB7K2M9QXW4T8RLA5C3N is now out for delivery.',
              'createdAt': _ago(minutes: 38),
            },
            {
              'title': 'Shipment booked',
              'body': 'Tracking number JBH4P8ZC2VY6N1KD9WQE is ready.',
              'createdAt': _ago(minutes: 24),
            },
          ],
        };
      case ('GET', ['customer', 'profile']):
        return {
          'profile': _profile,
          'mailboxes': _mailboxes,
          'activities': [
            {
              'description': 'Shipment create (JBH4P8ZC2VY6N1KD9WQE)',
              'createdAt': _ago(minutes: 24),
            },
            {'description': 'Signed in', 'createdAt': _ago(minutes: 31)},
          ],
        };
      case ('PUT', ['customer', 'profile']):
        _profile = {..._profile, ...body};
        return {'profile': _profile};
      case ('POST', ['customer', 'mailboxes']):
        _mailboxes.insert(0, {
          'id': 'm${_nextId++}',
          'mailboxNumber': 'REQUEST-7C41D09B2E5F',
          'plan': body['plan'],
          'companyName': body['companyName'],
          'renewalDate': _day(365),
          'status': 'pending',
          'packagesHeld': 0,
          'customer': {
            'name': _profile['name'],
            'email': _profile['email'],
          },
        });
        return {'emailSent': true};
      case ('GET', ['v1', 'riders', 'profile']):
        return {
          'riderProfile': {'is_active': _riderOnline},
        };
      case ('PATCH', ['v1', 'riders', 'status']):
        _riderOnline = body['is_active'] == true;
        return {};
      case ('PATCH', ['v1', 'riders', 'location']):
        return {};
      case ('GET', ['v1', 'riders', 'offers']):
        if (_offerExpires == null || _now.isAfter(_offerExpires!)) {
          _offerExpires = _now.add(const Duration(seconds: 30));
        }
        return {
          'offers': [
            if (_offerOpen && _riderOnline)
              {
                '_id': 'o1',
                'expiresAt': _offerExpires!.toIso8601String(),
                'shipmentId': _offerShipment,
              },
          ],
        };
      case ('POST', ['v1', 'riders', 'accept-job']):
        _offerOpen = false;
        _shipments.insert(0, _offerShipment);
        _move(_offerShipment, 'assigned', 'Pickup accepted by rider');
        return {};
      case ('POST', ['v1', 'riders', 'reject-job']):
        _offerOpen = false;
        return {};
      case ('GET', ['jobs']):
        final isRider = _signedIn?['role'] == 'rider';
        return {
          'jobs': [
            for (final shipment in _shipments)
              if (!isRider || shipment['status'] != 'booked')
                {
                  '_id': 'j${shipment['_id']}',
                  'status':
                      shipment['status'] == 'booked' ? 'queued' : 'assigned',
                  'scheduledAt': asJson(shipment['appointmentWindow'])['start'],
                  'shipmentId': shipment,
                },
          ],
        };
      case ('GET', ['v1', 'warehouse', 'mailboxes']):
        return {'mailboxes': _mailboxes};
      case ('POST', ['v1', 'warehouse', 'mailboxes']):
        _mailboxes.insert(0, {
          ...body,
          'id': 'm${_nextId++}',
          'status': 'active',
          'packagesHeld': 0,
          'customer': {'name': 'Customer', 'email': body['customerEmail']},
        });
        return {};
      case ('GET', ['reports', 'summary']):
        final counts = <String, int>{};
        for (final shipment in _shipments) {
          counts.update(asText(shipment['status']), (n) => n + 1,
              ifAbsent: () => 1);
        }
        return {
          'byStatus': [
            for (final entry in counts.entries)
              {'_id': entry.key, 'count': entry.value},
          ],
          'paidRevenue': 684.5,
        };
      case ('GET', ['v1', 'admin', 'users']):
        return {'users': _team};
      case ('POST', ['v1', 'admin', 'users']):
        _team.insert(0, {
          ..._member('u${_nextId++}', asText(body['name']),
              asText(body['role'])),
          'email': body['email'],
        });
        return {
          'temporaryPassword': 'demo-temporary-pass',
          'temporaryPasswordEmailSent': true,
        };
      case ('PATCH', ['v1', 'admin', 'users', final id, 'status']):
        _team.firstWhere((member) => member['id'] == id)['status'] =
            body['status'];
        return {};
      case ('DELETE', ['v1', 'admin', 'users', final id]):
        _team.removeWhere((member) => member['id'] == id);
        return {};
      case ('GET', ['v1', 'admin', 'dispatch-settings']):
        return {'autoDispatchEnabled': _autoDispatch};
      case ('PATCH', ['v1', 'admin', 'dispatch-settings']):
        _autoDispatch = body['autoDispatchEnabled'] == true;
        return {};
    }
    _fail(404, 'Not available in demo mode');
  }
}
