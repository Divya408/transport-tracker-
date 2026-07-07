import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart' as ll;
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/models/bus_model.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/repositories/bus_repository.dart';
import '../../core/services/location_service.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/error_dialog.dart';
import '../../widgets/status_indicator.dart';
import '../settings/settings_screen.dart';

/// The driver's control screen: pick their assigned bus, start a trip
/// (which begins pushing GPS updates to Firestore every
/// [AppConstants.locationUpdateIntervalSeconds] seconds), and stop it.
class DriverDashboardScreen extends StatefulWidget {
  const DriverDashboardScreen({super.key});

  @override
  State<DriverDashboardScreen> createState() => _DriverDashboardScreenState();
}

class _DriverDashboardScreenState extends State<DriverDashboardScreen> {
  final _busRepository = BusRepository();
  final _locationService = LocationService();
  final _mapController = MapController();

  Timer? _uploadTimer;
  Position? _lastPosition;
  bool _isTripActive = false;
  bool _isBusy = false;
  String? _selectedBusId;
  StreamSubscription<Position>? _positionSubscription;

  @override
  void dispose() {
    _uploadTimer?.cancel();
    _positionSubscription?.cancel();
    super.dispose();
  }

  Future<void> _startTrip(String busId) async {
    setState(() => _isBusy = true);
    try {
      await _locationService.ensurePermissions();
      final position = await _locationService.getCurrentPosition();
      final authProvider = context.read<AuthProvider>();
      final driverId = authProvider.userProfile!.uid;
      final driverName = authProvider.userProfile!.name;

      await _busRepository.startTrip(
        busId: busId,
        driverId: driverId,
        driverName: driverName,
        latitude: position.latitude,
        longitude: position.longitude,
        speed: _locationService.speedToKmh(position.speed),
      );

      _lastPosition = position;
      _selectedBusId = busId;

      // Live GPS stream keeps `_lastPosition` fresh in real time...
      _positionSubscription =
          _locationService.positionStream().listen((pos) {
        _lastPosition = pos;
      });

      // ...while this timer pushes a Firestore update every N seconds, as
      // specified, instead of on every single GPS tick (which would be
      // excessive writes and battery drain).
      _uploadTimer = Timer.periodic(
        const Duration(seconds: AppConstants.locationUpdateIntervalSeconds),
        (_) => _pushLatestPosition(),
      );

      setState(() {
        _isTripActive = true;
        _isBusy = false;
      });
    } catch (e) {
      setState(() => _isBusy = false);
      if (mounted) {
        showErrorDialog(context, e.toString().replaceFirst('Exception: ', ''));
      }
    }
  }

  Future<void> _pushLatestPosition() async {
    if (_lastPosition == null || _selectedBusId == null) return;
    try {
      await _busRepository.pushLocationUpdate(
        busId: _selectedBusId!,
        latitude: _lastPosition!.latitude,
        longitude: _lastPosition!.longitude,
        speed: _locationService.speedToKmh(_lastPosition!.speed),
      );
    } catch (_) {
      // Silently retried on the next tick — a single missed network write
      // shouldn't interrupt the driver's trip or throw a dialog every 3s.
    }
  }

  Future<void> _stopTrip() async {
    setState(() => _isBusy = true);
    _uploadTimer?.cancel();
    await _positionSubscription?.cancel();

    if (_selectedBusId != null) {
      await _busRepository.stopTrip(_selectedBusId!);
    }

    setState(() {
      _isTripActive = false;
      _isBusy = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Driver Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
      ),
      body: _isTripActive ? _buildActiveTripView() : _buildBusSelectionView(),
    );
  }

  Widget _buildBusSelectionView() {
    return StreamBuilder<List<BusModel>>(
      stream: _busRepository.watchAllBuses(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final buses = snapshot.data ?? [];
        if (buses.isEmpty) {
          return const Center(
            child: Text('No buses available. Ask an admin to add one.'),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: buses.length,
          itemBuilder: (context, index) {
            final bus = buses[index];
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                leading: const Icon(Icons.directions_bus),
                title: Text(bus.busName),
                subtitle: Text('Bus No. ${bus.busNumber} • ${bus.route}'),
                trailing: _isBusy
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : FilledButton(
                        onPressed: () => _startTrip(bus.busId),
                        child: const Text('Start Trip'),
                      ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildActiveTripView() {
    return StreamBuilder<BusModel?>(
      stream: _busRepository.watchBus(_selectedBusId!),
      builder: (context, snapshot) {
        final bus = snapshot.data;
        final point = bus != null
            ? ll.LatLng(bus.latitude, bus.longitude)
            : const ll.LatLng(0, 0);

        return Column(
          children: [
            Expanded(
              child: FlutterMap(
                mapController: _mapController,
                options: MapOptions(initialCenter: point, initialZoom: 15),
                children: [
                  TileLayer(
                    urlTemplate: 'https://{s}.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}{r}.png',
                    subdomains: const ['a', 'b', 'c', 'd'],
                    userAgentPackageName: 'com.example.transport_tracker',
                  ),
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: point,
                        width: 50,
                        height: 50,
                        child: const Icon(Icons.directions_bus,
                            color: Colors.blue, size: 36),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 8),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const StatusIndicator(isLive: true),
                      Text(
                        'Speed: ${bus?.speed.toStringAsFixed(0) ?? '0'} km/h',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  CustomButton(
                    label: 'Stop Trip',
                    icon: Icons.stop_circle_outlined,
                    backgroundColor: Colors.red.shade600,
                    isLoading: _isBusy,
                    onPressed: _stopTrip,
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
