import 'package:geolocator/geolocator.dart';

class LocationException implements Exception {
  const LocationException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// The phone's position as `[longitude, latitude]`, asking for permission if
/// needed.
Future<List<double>> currentPoint() async {
  try {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const LocationException('Turn on location services, then try again.');
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw const LocationException(
          'Allow location access in your phone’s settings to use this.');
    }
    final position = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
      timeLimit: const Duration(seconds: 12),
    );
    return [position.longitude, position.latitude];
  } on LocationException {
    rethrow;
  } catch (_) {
    throw const LocationException(
        'Couldn’t find your location. Try again outdoors or near a window.');
  }
}
