import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

import '../constants/app_constants.dart';

/// Represents a bus document stored under `buses/{busId}`.
class BusModel extends Equatable {
  final String busId;
  final String busName;
  final String busNumber;
  final String route;
  final double latitude;
  final double longitude;
  final double speed; // km/h
  final bool isOnline;
  final String driverId;
  final String driverName;
  final DateTime? lastUpdated;

  const BusModel({
    required this.busId,
    required this.busName,
    required this.busNumber,
    required this.route,
    required this.latitude,
    required this.longitude,
    required this.speed,
    required this.isOnline,
    required this.driverId,
    required this.driverName,
    this.lastUpdated,
  });

  factory BusModel.fromMap(Map<String, dynamic> map, String busId) {
    return BusModel(
      busId: busId,
      busName: map[FirestoreConstants.fieldBusName] as String? ?? '',
      busNumber: map[FirestoreConstants.fieldBusNumber] as String? ?? '',
      route: map[FirestoreConstants.fieldRoute] as String? ?? '',
      latitude: (map[FirestoreConstants.fieldLatitude] as num?)?.toDouble() ?? 0.0,
      longitude: (map[FirestoreConstants.fieldLongitude] as num?)?.toDouble() ?? 0.0,
      speed: (map[FirestoreConstants.fieldSpeed] as num?)?.toDouble() ?? 0.0,
      isOnline: map[FirestoreConstants.fieldIsOnline] as bool? ?? false,
      driverId: map[FirestoreConstants.fieldDriverId] as String? ?? '',
      driverName: map[FirestoreConstants.fieldDriverName] as String? ?? '',
      lastUpdated: (map[FirestoreConstants.fieldLastUpdated] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      FirestoreConstants.fieldBusName: busName,
      FirestoreConstants.fieldBusNumber: busNumber,
      FirestoreConstants.fieldRoute: route,
      FirestoreConstants.fieldLatitude: latitude,
      FirestoreConstants.fieldLongitude: longitude,
      FirestoreConstants.fieldSpeed: speed,
      FirestoreConstants.fieldIsOnline: isOnline,
      FirestoreConstants.fieldDriverId: driverId,
      FirestoreConstants.fieldDriverName: driverName,
      FirestoreConstants.fieldLastUpdated: FieldValue.serverTimestamp(),
    };
  }

  /// A bus only counts as truly "live" if it says it's online AND its last
  /// ping was recent. Prevents a crashed driver app from showing as live
  /// forever.
  bool get isActuallyLive {
    if (!isOnline || lastUpdated == null) return false;
    final secondsSinceUpdate = DateTime.now().difference(lastUpdated!).inSeconds;
    return secondsSinceUpdate <= AppConstants.staleThresholdSeconds;
  }

  BusModel copyWith({
    String? busName,
    String? busNumber,
    String? route,
    double? latitude,
    double? longitude,
    double? speed,
    bool? isOnline,
    String? driverId,
    String? driverName,
    DateTime? lastUpdated,
  }) {
    return BusModel(
      busId: busId,
      busName: busName ?? this.busName,
      busNumber: busNumber ?? this.busNumber,
      route: route ?? this.route,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      speed: speed ?? this.speed,
      isOnline: isOnline ?? this.isOnline,
      driverId: driverId ?? this.driverId,
      driverName: driverName ?? this.driverName,
      lastUpdated: lastUpdated ?? this.lastUpdated,
    );
  }

  @override
  List<Object?> get props => [
        busId,
        busName,
        busNumber,
        route,
        latitude,
        longitude,
        speed,
        isOnline,
        driverId,
        driverName,
        lastUpdated,
      ];
}
