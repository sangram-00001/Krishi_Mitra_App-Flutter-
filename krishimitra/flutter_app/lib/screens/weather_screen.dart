import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/weather_service.dart';
import '../utils/app_theme.dart';

class WeatherScreen extends StatefulWidget {
  const WeatherScreen({super.key});

  @override
  State<WeatherScreen> createState() => _WeatherScreenState();
}

class _WeatherScreenState extends State<WeatherScreen> {
  Map<String, dynamic>? _weatherData;
  bool _isLoading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadWeather();
  }

  Future<void> _loadWeather() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        setState(() {
          _error = 'Location permission denied';
          _isLoading = false;
        });
        return;
      }
      final pos = await Geolocator.getCurrentPosition();
      final token = context.read<AuthService>().token ?? '';
      final ws = WeatherService(token: token);
      final res =
          await ws.getWeather(latitude: pos.latitude, longitude: pos.longitude);
      setState(() {
        _isLoading = false;
        if (res['success']) {
          _weatherData = res['data'];
        } else {
          _error = res['message'];
        }
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _error = 'Failed to get location: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgLight,
      appBar: AppBar(
        title: const Text('Weather Information'),
        actions: [
          IconButton(
              icon: const Icon(Icons.refresh), onPressed: _loadWeather),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: AppTheme.primaryGreen),
                  SizedBox(height: 16),
                  Text('Fetching weather data...',
                      style: TextStyle(color: AppTheme.textMedium)),
                ],
              ),
            )
          : _error != null
              ? _buildError()
              : _weatherData != null
                  ? _buildWeatherContent()
                  : const SizedBox(),
    );
  }

  Widget _buildError() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.cloud_off, size: 60, color: AppTheme.textLight),
          const SizedBox(height: 16),
          Text(_error!, style: const TextStyle(color: AppTheme.textMedium)),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _loadWeather,
            icon: const Icon(Icons.refresh),
            label: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  Widget _buildWeatherContent() {
    final d = _weatherData!;
    final city = d['city'] ?? 'Your Location';
    final temp = (d['temperature'] as num?)?.toDouble() ?? 0.0;
    final feelsLike = (d['feels_like'] as num?)?.toDouble() ?? 0.0;
    final humidity = (d['humidity'] as num?)?.toDouble() ?? 0.0;
    final windSpeed = (d['wind_speed'] as num?)?.toDouble() ?? 0.0;
    final description = d['description'] ?? '';
    final icon = d['icon'] ?? '☁️';
    final forecast = d['forecast'] as List? ?? [];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          _buildMainWeatherCard(city, temp, feelsLike, description, icon),
          const SizedBox(height: 16),
          _buildDetailsGrid(humidity, windSpeed, d),
          const SizedBox(height: 16),
          _buildFarmingAdvice(temp, humidity, d),
          if (forecast.isNotEmpty) ...[
            const SizedBox(height: 16),
            _buildForecast(forecast),
          ],
        ],
      ),
    );
  }

  Widget _buildMainWeatherCard(String city, double temp, double feelsLike,
      String description, String icon) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0277BD), Color(0xFF0288D1), Color(0xFF03A9F4)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
              color: Colors.blue.withOpacity(0.4),
              blurRadius: 20,
              offset: const Offset(0, 8)),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.location_on, color: Colors.white70, size: 16),
              const SizedBox(width: 4),
              Text(city,
                  style: const TextStyle(color: Colors.white70, fontSize: 14)),
            ],
          ),
          const SizedBox(height: 12),
          Text(icon, style: const TextStyle(fontSize: 60)),
          const SizedBox(height: 8),
          Text(
            '${temp.toStringAsFixed(1)}°C',
            style: const TextStyle(
                color: Colors.white,
                fontSize: 52,
                fontWeight: FontWeight.bold),
          ),
          Text(
            description.toString().toUpperCase(),
            style: const TextStyle(
                color: Colors.white70, fontSize: 14, letterSpacing: 1),
          ),
          const SizedBox(height: 8),
          Text(
            'Feels like ${feelsLike.toStringAsFixed(1)}°C',
            style: const TextStyle(color: Colors.white60, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailsGrid(
      double humidity, double windSpeed, Map<String, dynamic> d) {
    final items = [
      {
        'icon': '💧',
        'label': 'Humidity',
        'value': '${humidity.toStringAsFixed(0)}%'
      },
      {
        'icon': '💨',
        'label': 'Wind Speed',
        'value': '${windSpeed.toStringAsFixed(1)} m/s'
      },
      {
        'icon': '🌧️',
        'label': 'Rainfall',
        'value': '${(d['rainfall'] ?? 0).toString()} mm'
      },
      {
        'icon': '👁️',
        'label': 'Visibility',
        'value': '${(d['visibility'] ?? 'N/A').toString()} km'
      },
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 2.0,
      ),
      itemCount: items.length,
      itemBuilder: (ctx, i) {
        final item = items[i];
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 8,
                  offset: const Offset(0, 2))
            ],
          ),
          child: Row(
            children: [
              Text(item['icon'] as String,
                  style: const TextStyle(fontSize: 24)),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(item['value'] as String,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textDark)),
                  Text(item['label'] as String,
                      style: const TextStyle(
                          fontSize: 11, color: AppTheme.textLight)),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFarmingAdvice(
      double temp, double humidity, Map<String, dynamic> d) {
    String advice;
    String emoji;
    Color color;

    if (temp > 35) {
      advice = 'High temperature alert! Irrigate your crops early morning or evening to reduce water loss.';
      emoji = '🌡️';
      color = Colors.orange;
    } else if (humidity > 80) {
      advice = 'High humidity detected. Watch for fungal diseases and ensure proper crop ventilation.';
      emoji = '💧';
      color = Colors.blue;
    } else if (temp < 15) {
      advice = 'Low temperature. Protect sensitive crops from cold stress. Consider row covers.';
      emoji = '❄️';
      color = Colors.lightBlue;
    } else {
      advice = 'Good farming weather! Ideal conditions for field work and crop growth.';
      emoji = '✅';
      color = AppTheme.primaryGreen;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 24)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Farming Advisory',
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: color)),
                const SizedBox(height: 4),
                Text(advice,
                    style: const TextStyle(
                        fontSize: 12, color: AppTheme.textMedium, height: 1.4)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildForecast(List forecast) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('5-Day Forecast',
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppTheme.textDark)),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 8,
                  offset: const Offset(0, 2))
            ],
          ),
          child: Column(
            children: forecast
                .take(5)
                .map((f) => _forecastRow(f as Map<String, dynamic>))
                .toList(),
          ),
        ),
      ],
    );
  }

  Widget _forecastRow(Map<String, dynamic> f) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          SizedBox(
              width: 80,
              child: Text(f['day'] ?? '',
                  style: const TextStyle(
                      fontWeight: FontWeight.w500, color: AppTheme.textDark))),
          Text(f['icon'] ?? '☁️', style: const TextStyle(fontSize: 20)),
          Text(f['description'] ?? '',
              style: const TextStyle(color: AppTheme.textMedium, fontSize: 12)),
          Text(
            '${f['min_temp'] ?? '-'}° / ${f['max_temp'] ?? '-'}°',
            style: const TextStyle(
                fontWeight: FontWeight.bold, color: AppTheme.textDark),
          ),
        ],
      ),
    );
  }
}
