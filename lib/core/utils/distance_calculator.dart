import 'dart:math';

import '../constants/app_constants.dart';

/// Pure math helpers for distance and ETA, kept dependency-free (no
/// geolocator import) so they're trivially unit-testable.
class DistanceCalculator {
  DistanceCalculator._();

  static const double _earthRadiusMeters = 6371000;

  /// Haversine formula — accurate enough for city-scale bus tracking.
  static double distanceInMeters({
    required double lat1,
    required double lon1,
    required double lat2,
    required double lon2,
  }) {
    final dLat = _degToRad(lat2 - lat1);
    final dLon = _degToRad(lon2 - lon1);

    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_degToRad(lat1)) *
            cos(_degToRad(lat2)) *
            sin(dLon / 2) *
            sin(dLon / 2);
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));

    return _earthRadiusMeters * c;
  }

  static double _degToRad(double deg) => deg * (pi / 180.0);

  static String formatDistance(double meters) {
    if (meters < 1000) {
      return '${meters.round()} m';
    }
    return '${(meters / 1000).toStringAsFixed(1)} km';
  }

  /// Estimated arrival time in minutes, given distance and the bus's
  /// current reported speed. Falls back to a sane average speed if the
  /// bus is momentarily stopped (e.g. at a signal), so ETA doesn't show
  /// infinity.
  static int estimatedMinutes({
    required double distanceMeters,
    required double busSpeedKmh,
  }) {
    final effectiveSpeedKmh =
        busSpeedKmh < 2.0 ? AppConstants.fallbackSpeedKmh : busSpeedKmh;
    final speedMetersPerMinute = (effectiveSpeedKmh * 1000) / 60;
    final minutes = distanceMeters / speedMetersPerMinute;
    return minutes.ceil().clamp(1, 999);
  }
}
