import 'package:flutter/material.dart';

import '../core/models/bus_model.dart';
import 'status_indicator.dart';

/// A single row in the passenger's bus list.
class BusListTile extends StatelessWidget {
  final BusModel bus;
  final VoidCallback onTap;

  const BusListTile({super.key, required this.bus, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isLive = bus.isActuallyLive;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor:
              isLive ? Colors.green.shade100 : Colors.grey.shade300,
          child: Icon(
            Icons.directions_bus,
            color: isLive ? Colors.green.shade700 : Colors.grey.shade600,
          ),
        ),
        title: Text(bus.busName, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text('Bus No. ${bus.busNumber} • ${bus.route}'),
        trailing: StatusIndicator(isLive: isLive),
      ),
    );
  }
}
