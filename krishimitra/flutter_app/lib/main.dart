import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'screens/landing_screen.dart';
import 'screens/farmer_dashboard_screen.dart';
import 'screens/admin_dashboard_screen.dart';
import 'services/auth_service.dart';
import 'utils/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final token = prefs.getString('auth_token');
  final role = prefs.getString('user_role');

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthService()),
      ],
      child: KrishiMitraApp(initialToken: token, initialRole: role),
    ),
  );
}

class KrishiMitraApp extends StatelessWidget {
  final String? initialToken;
  final String? initialRole;

  const KrishiMitraApp({super.key, this.initialToken, this.initialRole});

  @override
  Widget build(BuildContext context) {
    Widget home;
    if (initialToken != null && initialRole != null) {
      home = initialRole == 'admin'
          ? const AdminDashboardScreen()
          : const FarmerDashboardScreen();
    } else {
      home = const LandingScreen();
    }

    return MaterialApp(
      title: 'KrishiMitra AI',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: home,
      routes: {
        '/landing': (ctx) => const LandingScreen(),
        '/farmer-dashboard': (ctx) => const FarmerDashboardScreen(),
        '/admin-dashboard': (ctx) => const AdminDashboardScreen(),
      },
    );
  }
}
