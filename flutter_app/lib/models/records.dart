import 'shipment.dart';
import 'user.dart';

class CustomerProfile {
  const CustomerProfile({
    required this.name,
    required this.email,
    required this.phone,
    required this.address,
    this.mailboxes = const [],
    this.activities = const [],
  });

  final String name;
  final String email;
  final String phone;
  final Address address;
  final List<Mailbox> mailboxes;
  final List<Activity> activities;

  factory CustomerProfile.fromJson(Json json) {
    final profile = asJson(json['profile']);
    return CustomerProfile(
      name: asText(profile['name']),
      email: asText(profile['email']),
      phone: asText(profile['phone']),
      address: Address.fromJson(asJson(profile['address'])),
      mailboxes: asJsonList(json['mailboxes']).map(Mailbox.fromJson).toList(),
      activities:
          asJsonList(json['activities']).map(Activity.fromJson).toList(),
    );
  }
}

class Activity {
  const Activity(this.description, this.at);

  final String description;
  final DateTime? at;

  factory Activity.fromJson(Json json) =>
      Activity(asText(json['description']), asDate(json['createdAt']));
}

class Mailbox {
  const Mailbox({
    required this.id,
    required this.number,
    required this.plan,
    required this.status,
    required this.packagesHeld,
    this.company = '',
    this.keyFob = '',
    this.renewal,
    this.customerName = '',
    this.customerEmail = '',
  });

  final String id;
  final String number;
  final String plan;
  final String status;
  final int packagesHeld;
  final String company;
  final String keyFob;
  final DateTime? renewal;
  final String customerName;
  final String customerEmail;

  bool get isActive => status == 'active';

  factory Mailbox.fromJson(Json json) {
    final customer = asJson(json['customer']);
    return Mailbox(
      id: asText(json['id']),
      number: asText(json['mailboxNumber']),
      plan: asText(json['plan']),
      status: asText(json['status']),
      packagesHeld: (json['packagesHeld'] as num?)?.toInt() ?? 0,
      company: asText(json['companyName']),
      keyFob: asText(json['keyFobId']),
      renewal: DateTime.tryParse('${json['renewalDate']}'),
      customerName: asText(customer['name']),
      customerEmail: asText(customer['email']),
    );
  }
}

class Appointment {
  const Appointment({
    required this.id,
    required this.serviceType,
    required this.date,
    required this.slot,
    required this.status,
    this.customerName = '',
    this.customerPhone = '',
    this.notes = '',
  });

  final String id;
  final String serviceType;
  final DateTime? date;
  final String slot;
  final String status;
  final String customerName;
  final String customerPhone;
  final String notes;

  factory Appointment.fromJson(Json json) => Appointment(
        id: asText(json['id']),
        serviceType: asText(json['serviceType']),
        date: DateTime.tryParse('${json['appointmentDate']}'),
        slot: asText(json['timeSlot']),
        status: asText(json['status']),
        customerName: asText(json['customerName']),
        customerPhone: asText(json['customerPhone']),
        notes: asText(json['notes']),
      );
}

class NotificationItem {
  const NotificationItem(this.title, this.body, this.at);

  final String title;
  final String body;
  final DateTime? at;

  factory NotificationItem.fromJson(Json json) => NotificationItem(
      asText(json['title']), asText(json['body']), asDate(json['createdAt']));
}

class PickupJob {
  const PickupJob({
    required this.id,
    required this.status,
    required this.shipment,
    this.scheduledAt,
  });

  final String id;
  final String status;
  final DateTime? scheduledAt;
  final Shipment shipment;

  /// Jobs whose shipment was deleted come back without one and are dropped.
  static List<PickupJob> listFrom(Object? value) => [
        for (final json in asJsonList(value))
          if (json['shipmentId'] is Map)
            PickupJob(
              id: asText(json['_id']),
              status: asText(json['status']),
              scheduledAt: asDate(json['scheduledAt']),
              shipment: Shipment.fromJson(asJson(json['shipmentId'])),
            ),
      ];
}

class PickupOffer {
  const PickupOffer(this.id, this.expiresAt, this.shipment);

  final String id;
  final DateTime expiresAt;
  final Shipment shipment;

  static List<PickupOffer> listFrom(Object? value) => [
        for (final json in asJsonList(value))
          if (json['shipmentId'] is Map)
            PickupOffer(
              asText(json['_id']),
              asDate(json['expiresAt']) ?? DateTime.now().toUtc(),
              Shipment.fromJson(asJson(json['shipmentId'])),
            ),
      ];
}

class TeamMember {
  const TeamMember({
    required this.user,
    required this.isSuspended,
    required this.isOnline,
    required this.isBusy,
  });

  final User user;
  final bool isSuspended;
  final bool isOnline;
  final bool isBusy;

  bool get canTakeJob =>
      user.role == UserRole.rider && !isSuspended && isOnline && !isBusy;

  factory TeamMember.fromJson(Json json) {
    final availability = asJson(json['riderAvailability']);
    return TeamMember(
      user: User.fromJson(json),
      isSuspended: json['status'] == 'suspended',
      isOnline: availability['isActive'] == true,
      isBusy: availability['isAssigned'] == true,
    );
  }
}

class ReportSummary {
  const ReportSummary(this.counts, this.paidRevenue);

  final Map<ShipmentStatus, int> counts;
  final double paidRevenue;

  int get total => counts.values.fold(0, (sum, count) => sum + count);
  int get active => counts.entries
      .where((entry) => !entry.key.isClosed)
      .fold(0, (sum, entry) => sum + entry.value);

  factory ReportSummary.fromJson(Json json) => ReportSummary(
        {
          for (final row in asJsonList(json['byStatus']))
            ShipmentStatus.parse(row['_id']): (row['count'] as num).toInt(),
        },
        (json['paidRevenue'] as num?)?.toDouble() ?? 0,
      );
}
