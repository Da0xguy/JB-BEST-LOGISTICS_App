import 'package:flutter_test/flutter_test.dart';
import 'package:jb_best_logistics_mobile/core/business.dart';

void main() {
  test('estimate matches the website formula', () {
    final estimate = PickupEstimate.of(
        length: 14, width: 10, height: 8, weightLbs: 12, miles: 15);
    expect(estimate.tier, 'Medium');
    expect(estimate.total, 51.25);
    expect(estimate.deposit + estimate.balance, estimate.total);
  });

  test('a light but bulky box moves up a tier', () {
    PickupEstimate of(double side, double weight) => PickupEstimate.of(
        length: side, width: side, height: side, weightLbs: weight, miles: 1);
    expect(of(5, 5).tier, 'Small');
    expect(of(5, 40).tier, 'Large');
    expect(of(30, 5).tier, 'Freight');
  });

  test('Atlanta time follows daylight saving', () {
    expect(AtlantaTime.fromInstant(DateTime.utc(2026, 1, 15, 17)).hour, 12);
    expect(AtlantaTime.fromInstant(DateTime.utc(2026, 7, 15, 16)).hour, 12);
    for (final wall in [
      DateTime.utc(2026, 1, 15, 8),
      DateTime.utc(2026, 3, 8, 12),
      DateTime.utc(2026, 7, 15, 8),
      DateTime.utc(2026, 11, 1, 12),
    ]) {
      expect(AtlantaTime.fromInstant(AtlantaTime.toInstant(wall)), wall);
    }
  });

  test('pickup windows skip times that have passed', () {
    final monday = DateTime.utc(2026, 6, 1);
    expect(PickupHours.windows(monday, DateTime.utc(2026, 6, 1, 13)),
        hasLength(1));
    expect(PickupHours.windows(monday, DateTime.utc(2026, 6, 1, 18)), isEmpty);
    expect(PickupHours.windows(monday, DateTime.utc(2026, 5, 31)).first.slot,
        '08:00 - 12:00');
    expect(
        PickupHours.windows(DateTime.utc(2026, 6, 7), DateTime.utc(2026, 6, 1))
            .first
            .startHour,
        12);
  });

  test('tracking IDs are read from links, payloads and plain text', () {
    const id = 'JB7K2M9QXW4T8RLA5C3N';
    for (final raw in [
      id,
      ' ${id.toLowerCase()} ',
      'https://jb-bestlogistics.com/track/$id',
      'https://jb-bestlogistics.com/track/$id/?from=label',
      '{"trackingId":"$id","v":1}',
    ]) {
      expect(parseTrackingId(raw), id, reason: raw);
    }
    expect(parseTrackingId('https://example.com/'), isNull);
    expect(parseTrackingId(''), isNull);
  });
}
