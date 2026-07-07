import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/providers/auth_provider.dart';
import '../../widgets/loading_indicator.dart';
import '../admin/admin_dashboard_screen.dart';
import '../auth/login_screen.dart';
import '../driver/driver_dashboard_screen.dart';
import '../passenger/passenger_dashboard_screen.dart';

/// The single root widget after Firebase initializes. Watches
/// AuthProvider and routes to the correct screen: Login (unauthenticated),
/// a role-specific dashboard (authenticated), or a loading state while the
/// initial auth check resolves.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();

    switch (authProvider.status) {
      case AuthStatus.unknown:
        return const Scaffold(body: LoadingIndicator(message: 'Loading...'));

      case AuthStatus.unauthenticated:
        return const LoginScreen();

      case AuthStatus.authenticated:
        final role = authProvider.userProfile?.role;
        switch (role) {
          case AppConstants.roleDriver:
            return const DriverDashboardScreen();
          case AppConstants.roleAdmin:
            return const AdminDashboardScreen();
          case AppConstants.rolePassenger:
          default:
            return const PassengerDashboardScreen();
        }
    }
  }
}
