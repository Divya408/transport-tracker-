import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/models/bus_model.dart';
import '../../core/models/user_model.dart';
import '../../core/providers/bus_provider.dart';
import '../../core/services/firestore_service.dart';
import '../../widgets/error_dialog.dart';
import '../../widgets/status_indicator.dart';
import '../settings/settings_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final _firestoreService = FirestoreService();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    // Rebuilds the Scaffold so the FAB only shows on the Buses tab.
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) setState(() {});
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _showAddBusDialog() async {
    final nameController = TextEditingController();
    final numberController = TextEditingController();
    final routeController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add New Bus'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'Bus Name'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              TextFormField(
                controller: numberController,
                decoration: const InputDecoration(labelText: 'Bus Number'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              TextFormField(
                controller: routeController,
                decoration: const InputDecoration(labelText: 'Route (e.g. A to B)'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) Navigator.of(ctx).pop(true);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final success = await context.read<BusProvider>().addBus(
            busName: nameController.text,
            busNumber: numberController.text,
            route: routeController.text,
          );
      if (!success && mounted) {
        showErrorDialog(context, 'Failed to add bus. Please try again.');
      }
    }
  }

  Future<void> _confirmDeleteBus(BusModel bus) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Bus'),
        content: Text('Remove "${bus.busName}" permanently? This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await context.read<BusProvider>().deleteBus(bus.busId);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Buses', icon: Icon(Icons.directions_bus)),
            Tab(text: 'Drivers', icon: Icon(Icons.drive_eta)),
            Tab(text: 'Passengers', icon: Icon(Icons.people)),
          ],
        ),
      ),
      floatingActionButton: _tabController.index == 0
          ? FloatingActionButton.extended(
              onPressed: _showAddBusDialog,
              icon: const Icon(Icons.add),
              label: const Text('Add Bus'),
            )
          : null,
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildBusesTab(),
          _buildUsersTab(AppConstants.roleDriver),
          _buildUsersTab(AppConstants.rolePassenger),
        ],
      ),
    );
  }

  Widget _buildBusesTab() {
    return Consumer<BusProvider>(
      builder: (context, busProvider, _) {
        if (busProvider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }
        if (busProvider.buses.isEmpty) {
          return const Center(child: Text('No buses yet. Tap "Add Bus" to create one.'));
        }
        return ListView.builder(
          padding: const EdgeInsets.only(bottom: 80, top: 8),
          itemCount: busProvider.buses.length,
          itemBuilder: (context, index) {
            final bus = busProvider.buses[index];
            return Card(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: ListTile(
                leading: const Icon(Icons.directions_bus),
                title: Text(bus.busName),
                subtitle: Text(
                  'No. ${bus.busNumber} • ${bus.route}\n'
                  '${bus.driverName.isNotEmpty ? "Driver: ${bus.driverName}" : "No driver assigned"}',
                ),
                isThreeLine: true,
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    StatusIndicator(isLive: bus.isActuallyLive),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                      onPressed: () => _confirmDeleteBus(bus),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildUsersTab(String role) {
    return StreamBuilder<List<UserModel>>(
      stream: _firestoreService.watchUsersByRole(role),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final users = snapshot.data ?? [];
        if (users.isEmpty) {
          return Center(child: Text('No ${role}s registered yet.'));
        }
        return ListView.builder(
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemCount: users.length,
          itemBuilder: (context, index) {
            final user = users[index];
            return ListTile(
              leading: CircleAvatar(
                child: Text(user.name.isNotEmpty ? user.name[0].toUpperCase() : '?'),
              ),
              title: Text(user.name),
              subtitle: Text(user.email),
            );
          },
        );
      },
    );
  }
}
