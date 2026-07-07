import 'package:geolocator/geolocator.dart';

/// Wraps geolocator: handles permission requests and exposes a live
/// position stream. Speed comes straight from the device's GPS reading
/// (in m/s from geolocator; we convert to km/h for display/storage).
class LocationService {
  /// Ensures location services are on and permission is granted.
  /// Throws a descriptive [Exception] if not, so the UI can show a clear
  /// dialog instead of silently failing.
  Future<void> ensurePermissions() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception(
        'Location services are disabled. Please enable GPS to continue.',
      );
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw Exception(
          'Location permission denied. Enable it to share your trip.',
        );
      }
    }

    if (permission == LocationPermission.deniedForever) {
      throw Exception(
        'Location permission is permanently denied. '
        'Enable it from app settings to start a trip.',
      );
    }
  }

  Future<Position> getCurrentPosition() async {
    await ensurePermissions();
    return Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );
  }

  /// Live stream of position updates. Used by the driver dashboard together
  /// with a periodic Timer (see DriverDashboardScreen) to push updates to
  /// Firestore every [AppConstants.locationUpdateIntervalSeconds] seconds.
  Stream<Position> positionStream() {
    const settings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 0,
    );
    return Geolocator.getPositionStream(locationSettings: settings);
  }

  /// Converts geolocator's speed (m/s) to km/h, floored at zero to avoid
  /// tiny negative GPS noise values.
  double speedToKmh(double speedMetersPerSecond) {
    final kmh = speedMetersPerSecond * 3.6;
    return kmh < 0 ? 0 : kmh;
  }

  double distanceInMeters({
    required double startLat,
    required double startLng,
    required double endLat,
    required double endLng,
  }) {
    return Geolocator.distanceBetween(startLat, startLng, endLat, endLng);
  }
}
