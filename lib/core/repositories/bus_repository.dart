import '../models/bus_model.dart';
import '../services/firestore_service.dart';

/// Bus-related business logic sits here, on top of raw Firestore access.
class BusRepository {
  final FirestoreService _firestoreService;

  BusRepository({FirestoreService? firestoreService})
      : _firestoreService = firestoreService ?? FirestoreService();

  Stream<List<BusModel>> watchAllBuses() => _firestoreService.watchAllBuses();

  Stream<BusModel?> watchBus(String busId) =>
      _firestoreService.watchBus(busId);

  Stream<BusModel?> watchBusForDriver(String driverId) =>
      _firestoreService.watchBusForDriver(driverId);

  Future<String> addBus({
    required String busName,
    required String busNumber,
    required String route,
  }) {
    final bus = BusModel(
      busId: '',
      busName: busName.trim(),
      busNumber: busNumber.trim(),
      route: route.trim(),
      latitude: 0.0,
      longitude: 0.0,
      speed: 0.0,
      isOnline: false,
      driverId: '',
      driverName: '',
    );
    return _firestoreService.createBus(bus);
  }

  Future<void> deleteBus(String busId) => _firestoreService.deleteBus(busId);

  Future<void> startTrip({
    required String busId,
    required String driverId,
    required String driverName,
    required double latitude,
    required double longitude,
    required double speed,
  }) async {
    await _firestoreService.assignDriverToBus(
      busId: busId,
      driverId: driverId,
      driverName: driverName,
    );
    await _firestoreService.updateBusLocation(
      busId: busId,
      latitude: latitude,
      longitude: longitude,
      speed: speed,
      isOnline: true,
    );
  }

  Future<void> pushLocationUpdate({
    required String busId,
    required double latitude,
    required double longitude,
    required double speed,
  }) {
    return _firestoreService.updateBusLocation(
      busId: busId,
      latitude: latitude,
      longitude: longitude,
      speed: speed,
      isOnline: true,
    );
  }

  Future<void> stopTrip(String busId) {
    return _firestoreService.setBusOnlineStatus(busId, false);
  }
}
