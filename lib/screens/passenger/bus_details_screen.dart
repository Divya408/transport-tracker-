import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart' as ll;

import '../../core/models/bus_model.dart';
import '../../core/repositories/bus_repository.dart';
import '../../core/services/location_service.dart';
import '../../core/utils/distance_calculator.dart';
import '../../widgets/loading_indicator.dart';
import '../../widgets/status_indicator.dart';

/// Shows one bus on a live map. Rebuilds automatically on every Firestore
/// snapshot (no manual refresh/polling needed), which is what makes the
/// marker appear to move in real time as the driver's device pushes new
/// coordinates every few seconds.
class BusDetailsScreen extends StatefulWidget {
  final String busId;

  const BusDetailsScreen({super.key, required this.busId});

  @override
  State<BusDetailsScreen> createState() => _BusDetailsScreenState();
}

class _BusDetailsScreenState extends State<BusDetailsScreen> {
  final _busRepository = BusRepository();
  final _locationService = LocationService();
  final _mapController = MapController();

  Position? _passengerPosition;

  @override
  void initState() {
    super.initState();
    _loadPassengerLocation();
  }

  Future<void> _loadPassengerLocation() async {
    try {
      final position = await _locationService.getCurrentPosition();
      if (mounted) setState(() => _passengerPosition = position);
    } catch (_) {
      // Passenger location is optional (only needed for distance/ETA).
      // If denied, we still show the live bus map without that panel.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Live Bus Tracking')),
      body: StreamBuilder<BusModel?>(
        stream: _busRepository.watchBus(widget.busId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingIndicator(message: 'Fetching live location...');
          }

          final bus = snapshot.data;
          if (bus == null) {
            return const Center(child: Text('This bus no longer exists.'));
          }

          final busPoint = ll.LatLng(bus.latitude, bus.longitude);
          final isLive = bus.isActuallyLive;

          double? distanceMeters;
          int? etaMinutes;
          if (_passengerPosition != null && isLive) {
            distanceMeters = DistanceCalculator.distanceInMeters(
              lat1: _passengerPosition!.latitude,
              lon1: _passengerPosition!.longitude,
              lat2: bus.latitude,
              lon2: bus.longitude,
            );
            etaMinutes = DistanceCalculator.estimatedMinutes(
              distanceMeters: distanceMeters,
              busSpeedKmh: bus.speed,
            );
          }

          return Column(
            children: [
              Expanded(
                child: FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(initialCenter: busPoint, initialZoom: 15),
                  children: [
                    TileLayer(
                      urlTemplate: 'https://{s}.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}{r}.png',
                      subdomains: const ['a', 'b', 'c', 'd'],
                      userAgentPackageName: 'com.example.transport_tracker',
                    ),
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: busPoint,
                          width: 50,
                          height: 50,
                          child: Icon(
                            Icons.directions_bus,
                            color: isLive ? Colors.blue : Colors.grey,
                            size: 36,
                          ),
                        ),
                        if (_passengerPosition != null)
                          Marker(
                            point: ll.LatLng(
                              _passengerPosition!.latitude,
                              _passengerPosition!.longitude,
                            ),
                            width: 40,
                            height: 40,
                            child: const Icon(Icons.person_pin_circle,
                                color: Colors.deepOrange, size: 32),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              _buildInfoPanel(bus, isLive, distanceMeters, etaMinutes),
            ],
          );
        },
      ),
    );
  }

  Widget _buildInfoPanel(
    BusModel bus,
    bool isLive,
    double? distanceMeters,
    int? etaMinutes,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 8)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(bus.busName,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              StatusIndicator(isLive: isLive),
            ],
          ),
          const SizedBox(height: 4),
          Text('Bus No. ${bus.busNumber} • ${bus.route}',
              style: TextStyle(color: Colors.grey.shade600)),
          const Divider(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _StatColumn(
                icon: Icons.speed,
                label: 'Speed',
                value: isLive ? '${bus.speed.toStringAsFixed(0)} km/h' : '--',
              ),
              _StatColumn(
                icon: Icons.social_distance,
                label: 'Distance',
                value: distanceMeters != null
                    ? DistanceCalculator.formatDistance(distanceMeters)
                    : '--',
              ),
              _StatColumn(
                icon: Icons.timer_outlined,
                label: 'ETA',
                value: etaMinutes != null ? '$etaMinutes min' : '--',
              ),
            ],
          ),
          if (!isLive) ...[
            const SizedBox(height: 12),
            Text(
              'This bus is currently offline. Distance and ETA will '
              'appear once the driver starts a trip.',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatColumn extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _StatColumn({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: Theme.of(context).colorScheme.primary),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        Text(label, style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
      ],
    );
  }
}
