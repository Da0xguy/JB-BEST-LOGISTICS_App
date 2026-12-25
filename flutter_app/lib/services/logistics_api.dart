import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/records.dart';
import '../models/shipment.dart';
import '../models/user.dart';
import 'api_client.dart';
import 'auth_service.dart';

final logisticsApiProvider =
    Provider((ref) => LogisticsApi(ref.watch(apiClientProvider)));

/// Every call the website makes, by name.
class LogisticsApi {
  const LogisticsApi(this._client);

  final ApiClient _client;

  // Shipments
  Future<List<Shipment>> shipments() async =>
      asJsonList((await _client.get('/shipments'))['shipments'])
          .map(Shipment.fromJson)
          .toList();

  Future<Shipment> track(String trackingId) async {
    final body = await _client.get(
      '/shipments/track/${Uri.encodeComponent(trackingId.trim())}',
      auth: false,
    );
    return Shipment.fromJson(asJson(body['shipment']));
  }

  /// Returns the new tracking number.
  Future<String> bookPickup(Json booking) async =>
      asText((await _client.post('/v1/shipments/book', booking))[
          'trackingNumber']);

  Future<void> updateStatus(String id, ShipmentStatus status, {String? note}) =>
      _client.patch('/shipments/${Uri.encodeComponent(id)}/status', {
        'status': status.wire,
        if (note != null) 'note': note,
      });

  // Customer
  Future<CustomerProfile> profile() async =>
      CustomerProfile.fromJson(await _client.get('/customer/profile'));

  Future<void> saveProfile(Json profile) =>
      _client.put('/customer/profile', profile);

  Future<void> requestMailbox(String plan, String company) =>
      _client.post('/customer/mailboxes', {
        'plan': plan,
        if (company.isNotEmpty) 'companyName': company,
      });

  Future<List<NotificationItem>> notifications() async =>
      asJsonList((await _client.get('/notifications'))['notifications'])
          .map(NotificationItem.fromJson)
          .toList();

  // Appointments
  Future<List<Appointment>> appointments() async =>
      asJsonList((await _client.get('/appointments'))['appointments'])
          .map(Appointment.fromJson)
          .toList();

  Future<Appointment> bookAppointment(Json booking) async =>
      Appointment.fromJson(asJson(
          (await _client.post('/appointments', booking))['appointment']));

  // Riders
  Future<bool> riderOnline() async =>
      asJson((await _client.get('/v1/riders/profile'))['riderProfile'])[
          'is_active'] ==
      true;

  Future<void> setRiderOnline(bool online) =>
      _client.patch('/v1/riders/status', {'is_active': online});

  Future<void> sendRiderLocation(double longitude, double latitude) =>
      _client.patch('/v1/riders/location', {
        'location': {
          'type': 'Point',
          'coordinates': [longitude, latitude],
        },
      });

  Future<List<PickupOffer>> offers() async =>
      PickupOffer.listFrom((await _client.get('/v1/riders/offers'))['offers']);

  Future<void> answerOffer(String id, {required bool accept}) => _client.post(
      '/v1/riders/${accept ? 'accept' : 'reject'}-job', {'offerId': id});

  Future<List<PickupJob>> jobs() async =>
      PickupJob.listFrom((await _client.get('/jobs'))['jobs']);

  // Warehouse
  Future<List<Mailbox>> warehouseMailboxes() async =>
      asJsonList((await _client.get('/v1/warehouse/mailboxes'))['mailboxes'])
          .map(Mailbox.fromJson)
          .toList();

  Future<void> assignMailbox(Json mailbox) =>
      _client.post('/v1/warehouse/mailboxes', mailbox);

  // Admin
  Future<ReportSummary> report() async =>
      ReportSummary.fromJson(await _client.get('/reports/summary'));

  Future<List<TeamMember>> team() async =>
      asJsonList((await _client.get('/v1/admin/users'))['users'])
          .map(TeamMember.fromJson)
          .toList();

  /// Returns the temporary password and whether it was emailed.
  Future<(String?, bool)> addTeamMember(Json account) async {
    final body = await _client.post('/v1/admin/users', account);
    return (
      body['temporaryPassword'] as String?,
      body['temporaryPasswordEmailSent'] == true,
    );
  }

  Future<void> setSuspended(String id, bool suspended) => _client.patch(
      '/v1/admin/users/${Uri.encodeComponent(id)}/status',
      {'status': suspended ? 'suspended' : 'active'});

  Future<void> deleteTeamMember(String id) =>
      _client.delete('/v1/admin/users/${Uri.encodeComponent(id)}');

  Future<void> assignRider(String shipmentId, String riderId,
          DateTime? scheduledAt) =>
      _client.post(
          '/shipments/${Uri.encodeComponent(shipmentId)}/assign-rider', {
        'riderId': riderId,
        'scheduledAt':
            (scheduledAt ?? DateTime.now()).toUtc().toIso8601String(),
      });

  Future<bool> autoDispatch() async =>
      (await _client.get('/v1/admin/dispatch-settings'))[
          'autoDispatchEnabled'] ==
      true;

  Future<void> setAutoDispatch(bool enabled) => _client.patch(
      '/v1/admin/dispatch-settings', {'autoDispatchEnabled': enabled});
}

// Screens read these. They reload when the signed-in user changes.
String? _userId(Ref ref) =>
    ref.watch(authProvider.select((state) => state.user?.id));

final shipmentsProvider = FutureProvider<List<Shipment>>((ref) async {
  if (_userId(ref) == null) return const [];
  return ref.watch(logisticsApiProvider).shipments();
});

final profileProvider = FutureProvider<CustomerProfile?>((ref) async {
  _userId(ref);
  if (ref.read(authProvider).user?.role != UserRole.customer) return null;
  return ref.watch(logisticsApiProvider).profile();
});

final appointmentsProvider = FutureProvider<List<Appointment>>((ref) async {
  if (_userId(ref) == null) return const [];
  return ref.watch(logisticsApiProvider).appointments();
});

final notificationsProvider =
    FutureProvider<List<NotificationItem>>((ref) async {
  if (_userId(ref) == null) return const [];
  return ref.watch(logisticsApiProvider).notifications();
});

final trackedShipmentProvider =
    FutureProvider.autoDispose.family<Shipment, String>(
  (ref, id) => ref.watch(logisticsApiProvider).track(id),
);

final jobsProvider = FutureProvider<List<PickupJob>>((ref) async {
  if (_userId(ref) == null) return const [];
  return ref.watch(logisticsApiProvider).jobs();
});

final warehouseMailboxesProvider = FutureProvider<List<Mailbox>>((ref) async {
  if (_userId(ref) == null) return const [];
  return ref.watch(logisticsApiProvider).warehouseMailboxes();
});

final reportProvider = FutureProvider<ReportSummary>((ref) {
  _userId(ref);
  return ref.watch(logisticsApiProvider).report();
});

final teamProvider = FutureProvider<List<TeamMember>>((ref) {
  _userId(ref);
  return ref.watch(logisticsApiProvider).team();
});

final autoDispatchProvider = FutureProvider<bool>((ref) {
  _userId(ref);
  return ref.watch(logisticsApiProvider).autoDispatch();
});
