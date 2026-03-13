import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import '../services/auth_service.dart';
import '../utils/app_theme.dart';
import '../utils/api_constants.dart';
import 'landing_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  Map<String, dynamic>? _stats;
  List<dynamic> _users = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final token = context.read<AuthService>().token ?? '';
    final headers = {'Authorization': 'Bearer $token'};
    try {
      final statsRes =
          await http.get(Uri.parse(ApiConstants.adminStats), headers: headers);
      final usersRes =
          await http.get(Uri.parse(ApiConstants.adminUsers), headers: headers);

      setState(() {
        _isLoading = false;
        if (statsRes.statusCode == 200)
          _stats = jsonDecode(statsRes.body);
        if (usersRes.statusCode == 200)
          _users = jsonDecode(usersRes.body)['users'] ?? [];
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    return Scaffold(
      backgroundColor: AppTheme.bgLight,
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await auth.logout();
              if (context.mounted) {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const LandingScreen()),
                  (_) => false,
                );
              }
            },
          ),
        ],
        bottom: TabBar(
          controller: _tabCtrl,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          tabs: const [
            Tab(icon: Icon(Icons.dashboard), text: 'Overview'),
            Tab(icon: Icon(Icons.people), text: 'Users'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.primaryGreen))
          : TabBarView(
              controller: _tabCtrl,
              children: [_buildOverview(), _buildUsers()],
            ),
    );
  }

  Widget _buildOverview() {
    final stats = _stats ?? {};
    final statItems = [
      {'icon': '👤', 'title': 'Total Farmers', 'value': '${stats['total_farmers'] ?? 0}', 'color': AppTheme.primaryGreen},
      {'icon': '🌾', 'title': 'Crop Predictions', 'value': '${stats['total_predictions'] ?? 0}', 'color': AppTheme.accentOrange},
      {'icon': '🍃', 'title': 'Disease Scans', 'value': '${stats['total_disease_scans'] ?? 0}', 'color': const Color(0xFFC62828)},
      {'icon': '💬', 'title': 'Chat Sessions', 'value': '${stats['total_chats'] ?? 0}', 'color': const Color(0xFF0277BD)},
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('System Overview',
              style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textDark)),
          const SizedBox(height: 16),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              childAspectRatio: 1.3,
            ),
            itemCount: statItems.length,
            itemBuilder: (ctx, i) {
              final item = statItems[i];
              return Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black.withOpacity(0.06),
                        blurRadius: 10,
                        offset: const Offset(0, 3))
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(item['icon'] as String,
                        style: const TextStyle(fontSize: 28)),
                    Text(
                      item['value'] as String,
                      style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: item['color'] as Color),
                    ),
                    Text(item['title'] as String,
                        style: const TextStyle(
                            fontSize: 12, color: AppTheme.textMedium)),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildUsers() {
    if (_users.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.people_outline, size: 60, color: AppTheme.textLight),
            SizedBox(height: 16),
            Text('No users found',
                style: TextStyle(color: AppTheme.textMedium)),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: _users.length,
      itemBuilder: (ctx, i) {
        final user = _users[i] as Map<String, dynamic>;
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          child: ListTile(
            contentPadding: const EdgeInsets.all(14),
            leading: CircleAvatar(
              backgroundColor: AppTheme.primaryGreen.withOpacity(0.1),
              child: Text(
                (user['name'] ?? 'F')[0].toUpperCase(),
                style: const TextStyle(
                    color: AppTheme.primaryGreen, fontWeight: FontWeight.bold),
              ),
            ),
            title: Text(user['name'] ?? 'Unknown',
                style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(user['email'] ?? '',
                    style: const TextStyle(fontSize: 12)),
                const SizedBox(height: 2),
                Text('📍 ${user['location'] ?? 'N/A'}',
                    style: const TextStyle(
                        fontSize: 11, color: AppTheme.textLight)),
              ],
            ),
            trailing: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppTheme.lightGreen.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                user['role'] ?? 'farmer',
                style: const TextStyle(
                    color: AppTheme.primaryGreen,
                    fontSize: 11,
                    fontWeight: FontWeight.w500),
              ),
            ),
          ),
        );
      },
    );
  }
}
