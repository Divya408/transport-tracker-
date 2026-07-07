import 'package:cloud_firestore/cloud_firestore.dart';

import '../constants/app_constants.dart';
import '../models/bus_model.dart';
import '../models/user_model.dart';

/// All raw Firestore reads/writes live here. Repositories call into this;
/// nothing above the repository layer should import cloud_firestore
/// directly. That's what keeps the UI layer swappable/testable.
class FirestoreService {
  final FirebaseFirestore _db;

  FirestoreService({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection(FirestoreConstants.usersCollection);

  CollectionReference<Map<String, dynamic>> get _buses =>
      _db.collection(FirestoreConstants.busesCollection);

  // ---------------- Users ----------------

  Future<void> createUserDocument(UserModel user) {
    return _users.doc(user.uid).set(user.toMap());
  }

  Future<UserModel?> getUser(String uid) async {
    final doc = await _users.doc(uid).get();
    if (!doc.exists || doc.data() == null) return null;
    return UserModel.fromMap(doc.data()!, uid);
  }

  Stream<UserModel?> watchUser(String uid) {
    return _users.doc(uid).snapshots().map((doc) {
      if (!doc.exists || doc.data() == null) return null;
      return UserModel.fromMap(doc.data()!, uid);
    });
  }

  Stream<List<UserModel>> watchAllUsers() {
    return _users.snapshots().map(
          (snap) => snap.docs
              .map((d) => UserModel.fromMap(d.data(), d.id))
              .toList(),
        );
  }

  Stream<List<UserModel>> watchUsersByRole(String role) {
    return _users
        .where(FirestoreConstants.fieldRole, isEqualTo: role)
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => UserModel.fromMap(d.data(), d.id)).toList());
  }

  // ---------------- Buses ----------------

  Future<String> createBus(BusModel bus) async {
    final docRef = await _buses.add(bus.toMap());
    return docRef.id;
  }

  Future<void> deleteBus(String busId) {
    return _buses.doc(busId).delete();
  }

  Future<void> updateBusLocation({
    required String busId,
    required double latitude,
    required double longitude,
    required double speed,
    required bool isOnline,
  }) {
    return _buses.doc(busId).update({
      FirestoreConstants.fieldLatitude: latitude,
      FirestoreConstants.fieldLongitude: longitude,
      FirestoreConstants.fieldSpeed: speed,
      FirestoreConstants.fieldIsOnline: isOnline,
      FirestoreConstants.fieldLastUpdated: FieldValue.serverTimestamp(),
    });
  }

  Future<void> setBusOnlineStatus(String busId, bool isOnline) {
    return _buses.doc(busId).update({
      FirestoreConstants.fieldIsOnline: isOnline,
      FirestoreConstants.fieldLastUpdated: FieldValue.serverTimestamp(),
    });
  }

  /// Assigns a driver to a bus when they start a trip, so an admin can see
  /// who is currently driving which bus.
  Future<void> assignDriverToBus({
    required String busId,
    required String driverId,
    required String driverName,
  }) {
    return _buses.doc(busId).update({
      FirestoreConstants.fieldDriverId: driverId,
      FirestoreConstants.fieldDriverName: driverName,
    });
  }

  Stream<List<BusModel>> watchAllBuses() {
    return _buses.snapshots().map(
          (snap) =>
              snap.docs.map((d) => BusModel.fromMap(d.data(), d.id)).toList(),
        );
  }

  Stream<BusModel?> watchBus(String busId) {
    return _buses.doc(busId).snapshots().map((doc) {
      if (!doc.exists || doc.data() == null) return null;
      return BusModel.fromMap(doc.data()!, doc.id);
    });
  }

  /// Finds the bus currently assigned to a given driver (used when a
  /// driver re-opens the app mid-trip so they land back on the right bus).
  Stream<BusModel?> watchBusForDriver(String driverId) {
    return _buses
        .where(FirestoreConstants.fieldDriverId, isEqualTo: driverId)
        .limit(1)
        .snapshots()
        .map((snap) {
      if (snap.docs.isEmpty) return null;
      return BusModel.fromMap(snap.docs.first.data(), snap.docs.first.id);
    });
  }
}
