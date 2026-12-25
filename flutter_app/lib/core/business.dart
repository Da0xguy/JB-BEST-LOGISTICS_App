import 'dart:math' as math;

/// Facts and rules shared with the website. Keep these in step with it.
abstract final class Store {
  static const name = 'JB & Best Logistics';
  static const phoneDisplay = '+1 949-844-1280';
  static const phoneUri = 'tel:+19498441280';
  static const email = 'jb.bestlogistics@gmail.com';
  static const street = '1900 The Exchange SE, Suite 500';
  static const cityLine = 'Atlanta, GA 30339';
  static const address = '$street, $cityLine';
  static const mapsUri =
      'https://www.google.com/maps/search/?api=1&query=1900+The+Exchange+SE+Suite+500+Atlanta+GA+30339';
  static const trackUrl = 'https://jb-bestlogistics.com/track/';
}

/// The store runs on Atlanta time whatever the phone's own time zone is.
///
/// "Wall" values are [DateTime.utc] instances whose fields read as the clock
/// on the wall in Atlanta. They must be converted before being sent anywhere.
abstract final class AtlantaTime {
  static DateTime now([DateTime? instant]) => fromInstant(
        instant ?? DateTime.now(),
      );

  static DateTime fromInstant(DateTime instant) {
    final standard = instant.toUtc().subtract(const Duration(hours: 5));
    return _isDaylight(standard)
        ? standard.add(const Duration(hours: 1))
        : standard;
  }

  static DateTime toInstant(DateTime wall) => wall
      .add(Duration(hours: _isDaylight(wall) ? 4 : 5));

  static bool _isDaylight(DateTime wall) {
    DateTime sunday(int month, int nth) {
      final first = DateTime.utc(wall.year, month);
      return first.add(Duration(days: (7 - first.weekday) % 7 + 7 * (nth - 1)));
    }

    final start = sunday(3, 2).add(const Duration(hours: 2));
    final end = sunday(11, 1).add(const Duration(hours: 1));
    return !wall.isBefore(start) && wall.isBefore(end);
  }
}

/// Pickup hours: Mon-Sat 8 AM-9 PM, Sun 12 PM-8 PM.
abstract final class PickupHours {
  static (int, int) forDay(DateTime wall) =>
      wall.weekday == DateTime.sunday ? (12, 20) : (8, 21);

  static bool isOpen(DateTime wall) {
    final (open, close) = forDay(wall);
    return wall.hour >= open && wall.hour < close;
  }

  static List<PickupWindow> windows(DateTime day, DateTime now) {
    final all = day.weekday == DateTime.sunday
        ? const [
            PickupWindow('Afternoon', 12, 16),
            PickupWindow('Evening', 16, 20),
          ]
        : const [
            PickupWindow('Morning', 8, 12),
            PickupWindow('Afternoon', 12, 16),
            PickupWindow('Evening', 16, 21),
          ];
    return [
      for (final window in all)
        if (window.startOn(day).isAfter(now)) window,
    ];
  }
}

class PickupWindow {
  const PickupWindow(this.label, this.startHour, this.endHour);

  final String label;
  final int startHour;
  final int endHour;

  DateTime startOn(DateTime day) =>
      DateTime.utc(day.year, day.month, day.day, startHour);
  DateTime endOn(DateTime day) =>
      DateTime.utc(day.year, day.month, day.day, endHour);

  static String _hour(int hour) =>
      '${hour % 12 == 0 ? 12 : hour % 12} ${hour < 12 ? 'AM' : 'PM'}';

  String get hours => '${_hour(startHour)} – ${_hour(endHour)}';

  /// Format the website stores: `13:00 - 17:00`.
  String get slot => '${'$startHour'.padLeft(2, '0')}:00 - '
      '${'$endHour'.padLeft(2, '0')}:00';

  @override
  bool operator ==(Object other) =>
      other is PickupWindow &&
      other.startHour == startHour &&
      other.endHour == endHour;

  @override
  int get hashCode => Object.hash(startHour, endHour);
}

/// Same formula as the website's `pricingEngine.ts`.
class PickupEstimate {
  const PickupEstimate({
    required this.tier,
    required this.baseRate,
    required this.miles,
  });

  static const ratePerMile = 1.75;

  final String tier;
  final double baseRate;
  final int miles;

  double get mileageCost => _cents(miles * ratePerMile);
  double get total => _cents(baseRate + mileageCost);
  double get deposit => _cents(total * 0.5);
  double get balance => _cents(total - deposit);

  static double _cents(double value) => (value * 100).round() / 100;

  factory PickupEstimate.of({
    required double length,
    required double width,
    required double height,
    required double weightLbs,
    required int miles,
  }) {
    final volume = math.max(1, length * width * height);
    final (tier, rate) = switch ((volume, weightLbs)) {
      (<= 500, <= 10) => ('Small', 15.0),
      (<= 1800, <= 30) => ('Medium', 25.0),
      (<= 5000, <= 70) => ('Large', 40.0),
      _ => ('Freight', 75.0),
    };
    return PickupEstimate(
      tier: tier,
      baseRate: rate,
      miles: math.max(1, miles),
    );
  }
}

const poundsToKg = 0.453592;

/// Approximate coordinates for Georgia cities, `[longitude, latitude]`.
/// The API needs a point for both ends of a delivery.
abstract final class GeorgiaCities {
  static const atlanta = [-84.388, 33.749];

  static const _points = <String, List<double>>{
    'atlanta': atlanta,
    'savannah': [-81.0912, 32.0809],
    'augusta': [-81.9748, 33.4735],
    'columbus': [-84.9877, 32.4610],
    'macon': [-83.6324, 32.8407],
    'athens': [-83.3576, 33.9519],
    'sandy springs': [-84.3733, 33.9304],
    'roswell': [-84.3616, 34.0232],
    'alpharetta': [-84.2941, 34.0754],
    'marietta': [-84.5499, 33.9526],
    'smyrna': [-84.5144, 33.8840],
    'decatur': [-84.2963, 33.7748],
    'johns creek': [-84.1986, 34.0289],
    'warner robins': [-83.6243, 32.6130],
    'albany': [-84.1557, 31.5785],
    'valdosta': [-83.2785, 30.8327],
    'lawrenceville': [-83.9880, 33.9562],
    'duluth': [-84.1446, 34.0029],
    'norcross': [-84.2135, 33.9412],
    'gainesville': [-83.8241, 34.2979],
    'rome': [-85.1647, 34.2570],
    'peachtree city': [-84.5963, 33.3968],
    'newnan': [-84.7997, 33.3807],
    'kennesaw': [-84.6155, 34.0234],
    'dunwoody': [-84.3346, 33.9462],
    'brookhaven': [-84.3365, 33.8651],
    'stone mountain': [-84.1702, 33.8082],
    'college park': [-84.4494, 33.6534],
    'conyers': [-84.0177, 33.6676],
    'statesboro': [-81.7832, 32.4488],
    'brunswick': [-81.4915, 31.1499],
    'dalton': [-84.9702, 34.7698],
    'stockbridge': [-84.2338, 33.5443],
    'mcdonough': [-84.1469, 33.4473],
    'buford': [-84.0044, 34.1207],
    'woodstock': [-84.5194, 34.1015],
    'canton': [-84.4908, 34.2368],
    'cumming': [-84.1402, 34.2073],
    'douglasville': [-84.7477, 33.7515],
    'carrollton': [-85.0766, 33.5801],
  };

  static List<double>? find(String city) => _points[city.trim().toLowerCase()];

  /// Road distance estimate between two known cities, or null.
  static int? miles(String from, String to) {
    final a = find(from);
    final b = find(to);
    if (a == null || b == null) return null;
    if (identical(a, b)) return 10;
    double rad(double degrees) => degrees * math.pi / 180;
    final h = math.pow(math.sin(rad(b[1] - a[1]) / 2), 2) +
        math.cos(rad(a[1])) *
            math.cos(rad(b[1])) *
            math.pow(math.sin(rad(b[0] - a[0]) / 2), 2);
    final straight = 3958.8 * 2 * math.asin(math.sqrt(h));
    return (straight * 1.18).round().clamp(5, 500);
  }
}

/// Reads a tracking ID from anything the website prints in a QR code:
/// a tracking link, a JSON payload or the bare ID.
String? parseTrackingId(String raw) {
  var value = raw.trim();
  final json = RegExp(r'"trackingId"\s*:\s*"([^"]+)"').firstMatch(value);
  if (json != null) {
    value = json.group(1)!;
  } else if (RegExp(r'^https?://', caseSensitive: false).hasMatch(value)) {
    final segments = Uri.tryParse(value)
            ?.pathSegments
            .where((segment) => segment.isNotEmpty)
            .toList() ??
        const [];
    value = segments.isEmpty ? '' : segments.last;
  }
  value = value.trim().toUpperCase();
  return RegExp(r'^[A-Z0-9][A-Z0-9-]{2,39}$').hasMatch(value) ? value : null;
}
