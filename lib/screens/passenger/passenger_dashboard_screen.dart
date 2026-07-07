import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/models/bus_model.dart';
import '../../core/providers/bus_provider.dart';
import '../../widgets/bus_list_tile.dart';
import '../settings/settings_screen.dart';
import 'bus_details_screen.dart';

class PassengerDashboardScreen extends StatelessWidget {
  const PassengerDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final busProvider = context.watch<BusProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Available Buses'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
      ),
      body: _buildBody(context, busProvider),
    );
  }

  Widget _buildBody(BuildContext context, BusProvider busProvider) {
    if (busProvider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (busProvider.buses.isEmpty) {
      return const Center(child: Text('No buses have been added yet.'));
    }

    final sortedBuses = List<BusModel>.from(busProvider.buses)
      ..sort((a, b) {
        // Live buses float to the top so passengers see active trips first.
        if (a.isActuallyLive == b.isActuallyLive) {
          return a.busName.compareTo(b.busName);
        }
        return a.isActuallyLive ? -1 : 1;
      });

    return RefreshIndicator(
      onRefresh: () async {
        // Firestore snapshots already push updates automatically; this
        // gives users the familiar pull-to-refresh affordance too.
        await Future.delayed(const Duration(milliseconds: 400));
      },
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: sortedBuses.length,
        itemBuilder: (context, index) {
          final bus = sortedBuses[index];
          return BusListTile(
            bus: bus,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => BusDetailsScreen(busId: bus.busId),
              ),
            ),
          );
        },
      ),
    );
  }
}
