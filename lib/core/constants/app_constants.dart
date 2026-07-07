/// Global, app-wide constants.
class AppConstants {
  AppConstants._();

  static const String appName = 'Transport Tracker';

  // Location update interval for drivers (in seconds), per spec.
  static const int locationUpdateIntervalSeconds = 3;

  // A bus is considered "stale" (driver likely disconnected) if its
  // lastUpdated timestamp is older than this, even if isOnline is true.
  static const int staleThresholdSeconds = 15;

  // Average city-bus speed (km/h) used as a fallback for ETA calculation
  // when the bus is stationary or has not reported a speed yet.
  static const double fallbackSpeedKmh = 20.0;

  // Roles
  static const String roleDriver = 'driver';
  static const String rolePassenger = 'passenger';
  static const String roleAdmin = 'admin';
}

/// Firestore collection & field names, centralised so a typo can't
/// silently break a query.
class FirestoreConstants {
  FirestoreConstants._();

  static const String usersCollection = 'users';
  static const String busesCollection = 'buses';

  // users/{uid}
  static const String fieldName = 'name';
  static const String fieldEmail = 'email';
  static const String fieldRole = 'role';
  static const String fieldUid = 'uid';
  static const String fieldCreatedAt = 'createdAt';

  // buses/{busId}
  static const String fieldBusName = 'busName';
  static const String fieldBusNumber = 'busNumber';
  static const String fieldLatitude = 'latitude';
  static const String fieldLongitude = 'longitude';
  static const String fieldSpeed = 'speed';
  static const String fieldIsOnline = 'isOnline';
  static const String fieldDriverId = 'driverId';
  static const String fieldDriverName = 'driverName';
  static const String fieldLastUpdated = 'lastUpdated';
  static const String fieldRoute = 'route';
}
