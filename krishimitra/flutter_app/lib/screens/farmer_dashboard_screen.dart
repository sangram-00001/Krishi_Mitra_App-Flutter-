import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../utils/app_theme.dart';
import 'crop_recommendation_screen.dart';
import 'disease_detection_screen.dart';
import 'weather_screen.dart';
import 'chatbot_screen.dart';
import 'landing_screen.dart';

class FarmerDashboardScreen extends StatelessWidget {
  const FarmerDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final user = auth.currentUser;

    return Scaffold(
      backgroundColor: AppTheme.bgLight,
      appBar: AppBar(
        title: const Text('KrishiMitra AI'),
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
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildGreetingCard(user?.name ?? 'Farmer'),
            const SizedBox(height: 24),
            const Text(
              'What would you like to do today?',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppTheme.textDark,
              ),
            ),
            const SizedBox(height: 16),
            _buildModuleGrid(context),
            const SizedBox(height: 24),
            _buildTipsCard(),
          ],
        ),
      ),
    );
  }

  Widget _buildGreetingCard(String name) {
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'Good Morning'
        : hour < 17
            ? 'Good Afternoon'
            : 'Good Evening';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.primaryGreen, AppTheme.darkGreen],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryGreen.withOpacity(0.4),
            blurRadius: 15,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$greeting,',
                  style: const TextStyle(color: Colors.white70, fontSize: 14),
                ),
                const SizedBox(height: 4),
                Text(
                  name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  '🌱 Ready to grow smarter today?',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ],
            ),
          ),
          Container(
            width: 70,
            height: 70,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: Text('🌾', style: TextStyle(fontSize: 36)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModuleGrid(BuildContext context) {
    final modules = [
      {
        'icon': '🌱',
        'title': 'Crop\nRecommendation',
        'subtitle': 'AI-powered crop selection',
        'color': const Color(0xFF43A047),
        'bgColor': const Color(0xFFE8F5E9),
        'screen': const CropRecommendationScreen(),
      },
      {
        'icon': '🍃',
        'title': 'Disease\nDetection',
        'subtitle': 'Scan leaf for diseases',
        'color': const Color(0xFF2E7D32),
        'bgColor': const Color(0xFFF1F8E9),
        'screen': const DiseaseDetectionScreen(),
      },
      {
        'icon': '🌤️',
        'title': 'Weather\nInfo',
        'subtitle': 'Real-time weather data',
        'color': const Color(0xFF0288D1),
        'bgColor': const Color(0xFFE1F5FE),
        'screen': const WeatherScreen(),
      },
      {
        'icon': '🤖',
        'title': 'AI\nChatbot',
        'subtitle': 'Agriculture assistant',
        'color': const Color(0xFFFF8F00),
        'bgColor': const Color(0xFFFFF8E1),
        'screen': const ChatbotScreen(),
      },
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        childAspectRatio: 1.0,
      ),
      itemCount: modules.length,
      itemBuilder: (ctx, i) {
        final m = modules[i];
        return _moduleCard(ctx, m);
      },
    );
  }

  Widget _moduleCard(BuildContext context, Map<String, dynamic> module) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => module['screen'] as Widget),
      ),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: (module['bgColor'] as Color),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: (module['color'] as Color).withOpacity(0.3),
          ),
          boxShadow: [
            BoxShadow(
              color: (module['color'] as Color).withOpacity(0.15),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: (module['color'] as Color).withOpacity(0.15),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Center(
                child: Text(module['icon'] as String,
                    style: const TextStyle(fontSize: 26)),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  module['title'] as String,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: module['color'] as Color,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  module['subtitle'] as String,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppTheme.textMedium,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTipsCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3E0),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.accentOrange.withOpacity(0.3)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('💡', style: TextStyle(fontSize: 24)),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Farming Tip of the Day',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: AppTheme.accentOrange,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Regularly test your soil pH to ensure optimal nutrient availability. Most crops grow best in slightly acidic soil (pH 6.0–7.0).',
                  style: TextStyle(fontSize: 12, color: AppTheme.textMedium),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
