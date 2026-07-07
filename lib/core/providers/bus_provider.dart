import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/bus_model.dart';
import '../repositories/bus_repository.dart';

/// Holds the live list of buses (for passenger bus-list & admin dashboard)
/// and exposes CRUD actions for admins.
class BusProvider extends ChangeNotifier {
  final BusRepository _busRepository;

  BusProvider({BusRepository? busRepository})
      : _busRepository = busRepository ?? BusRepository() {
    _subscribeToBuses();
  }

  List<BusModel> buses = [];
  bool isLoading = true;
  String? errorMessage;

  StreamSubscription<List<BusModel>>? _busSubscription;

  void _subscribeToBuses() {
    _busSubscription = _busRepository.watchAllBuses().listen(
      (list) {
        buses = list;
        isLoading = false;
        notifyListeners();
      },
      onError: (e) {
        errorMessage = e.toString();
        isLoading = false;
        notifyListeners();
      },
    );
  }

  Future<bool> addBus({
    required String busName,
    required String busNumber,
    required String route,
  }) async {
    try {
      await _busRepository.addBus(
        busName: busName,
        busNumber: busNumber,
        route: route,
      );
      return true;
    } catch (e) {
      errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteBus(String busId) async {
    try {
      await _busRepository.deleteBus(busId);
      return true;
    } catch (e) {
      errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  @override
  void dispose() {
    _busSubscription?.cancel();
    super.dispose();
  }
}
