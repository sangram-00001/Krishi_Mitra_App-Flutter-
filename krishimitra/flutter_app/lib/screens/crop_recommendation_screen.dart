import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:geolocator/geolocator.dart';
import '../services/auth_service.dart';
import '../services/crop_service.dart';
import '../services/weather_service.dart';
import '../utils/app_theme.dart';

class CropRecommendationScreen extends StatefulWidget {
  const CropRecommendationScreen({super.key});

  @override
  State<CropRecommendationScreen> createState() =>
      _CropRecommendationScreenState();
}

class _CropRecommendationScreenState extends State<CropRecommendationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nCtrl = TextEditingController();
  final _pCtrl = TextEditingController();
  final _kCtrl = TextEditingController();
  final _phCtrl = TextEditingController();

  double? _temperature;
  double? _humidity;
  double? _rainfall;
  bool _isLoadingWeather = false;
  bool _isPredicting = false;
  Map<String, dynamic>? _result;

  @override
  void dispose() {
    _nCtrl.dispose();
    _pCtrl.dispose();
    _kCtrl.dispose();
    _phCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchWeather() async {
    setState(() => _isLoadingWeather = true);
    try {
      final permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        _showError('Location permission denied');
        setState(() => _isLoadingWeather = false);
        return;
      }
      final pos = await Geolocator.getCurrentPosition();
      final token = context.read<AuthService>().token ?? '';
      final ws = WeatherService(token: token);
      final res = await ws.getWeather(
          latitude: pos.latitude, longitude: pos.longitude);

      if (res['success']) {
        final data = res['data'];
        setState(() {
          _temperature = (data['temperature'] as num).toDouble();
          _humidity = (data['humidity'] as num).toDouble();
          _rainfall = (data['rainfall'] as num?)?.toDouble() ?? 0.0;
        });
      }
    } catch (e) {
      _showError('Failed to get weather data');
    }
    setState(() => _isLoadingWeather = false);
  }

  Future<void> _predict() async {
    if (!_formKey.currentState!.validate()) return;
    if (_temperature == null) {
      _showError('Please fetch weather data first');
      return;
    }

    setState(() => _isPredicting = true);
    final token = context.read<AuthService>().token ?? '';
    final cs = CropService(token: token);

    final res = await cs.predictCrop(
      nitrogen: double.parse(_nCtrl.text),
      phosphorus: double.parse(_pCtrl.text),
      potassium: double.parse(_kCtrl.text),
      ph: double.parse(_phCtrl.text),
      temperature: _temperature!,
      humidity: _humidity!,
      rainfall: _rainfall!,
    );

    setState(() {
      _isPredicting = false;
      if (res['success']) {
        _result = res['data'];
      }
    });

    if (!res['success']) _showError(res['message']);
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: Colors.red));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgLight,
      appBar: AppBar(title: const Text('Crop Recommendation')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildInfoBanner(),
              const SizedBox(height: 20),
              _buildSoilSection(),
              const SizedBox(height: 20),
              _buildWeatherSection(),
              const SizedBox(height: 28),
              _buildPredictButton(),
              if (_result != null) ...[
                const SizedBox(height: 24),
                _buildResultCard(),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoBanner() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.primaryGreen.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.primaryGreen.withOpacity(0.3)),
      ),
      child: const Row(
        children: [
          Text('🌱', style: TextStyle(fontSize: 22)),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Enter your soil parameters and fetch weather data to get the best crop recommendation.',
              style: TextStyle(fontSize: 13, color: AppTheme.darkGreen),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSoilSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Soil Parameters',
            style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: AppTheme.textDark)),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _soilField(_nCtrl, 'Nitrogen (N)', 'kg/ha')),
            const SizedBox(width: 12),
            Expanded(child: _soilField(_pCtrl, 'Phosphorus (P)', 'kg/ha')),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _soilField(_kCtrl, 'Potassium (K)', 'kg/ha')),
            const SizedBox(width: 12),
            Expanded(child: _soilField(_phCtrl, 'pH Value', '0-14')),
          ],
        ),
      ],
    );
  }

  Widget _soilField(
      TextEditingController ctrl, String label, String hint) {
    return TextFormField(
      controller: ctrl,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        hintStyle: const TextStyle(fontSize: 11),
      ),
      validator: (v) {
        if (v == null || v.isEmpty) return 'Required';
        if (double.tryParse(v) == null) return 'Invalid number';
        return null;
      },
    );
  }

  Widget _buildWeatherSection() {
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
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Weather Data',
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textDark)),
              ElevatedButton.icon(
                onPressed: _isLoadingWeather ? null : _fetchWeather,
                icon: _isLoadingWeather
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                    : const Icon(Icons.location_on, size: 16),
                label: Text(_isLoadingWeather ? 'Fetching...' : 'Auto Fetch'),
                style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    textStyle: const TextStyle(fontSize: 13)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_temperature != null)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _weatherItem('🌡️', '${_temperature!.toStringAsFixed(1)}°C',
                    'Temperature'),
                _weatherItem('💧', '${_humidity!.toStringAsFixed(1)}%',
                    'Humidity'),
                _weatherItem(
                    '🌧️', '${_rainfall!.toStringAsFixed(1)} mm', 'Rainfall'),
              ],
            )
          else
            const Center(
              child: Text('Tap "Auto Fetch" to get weather for your location',
                  style: TextStyle(color: AppTheme.textLight, fontSize: 12)),
            ),
        ],
      ),
    );
  }

  Widget _weatherItem(String emoji, String value, String label) {
    return Column(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 24)),
        const SizedBox(height: 4),
        Text(value,
            style: const TextStyle(
                fontWeight: FontWeight.bold, color: AppTheme.textDark)),
        Text(label,
            style: const TextStyle(fontSize: 11, color: AppTheme.textLight)),
      ],
    );
  }

  Widget _buildPredictButton() {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        onPressed: _isPredicting ? null : _predict,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.primaryGreen,
        ),
        child: _isPredicting
            ? const CircularProgressIndicator(color: Colors.white)
            : const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.agriculture),
                  SizedBox(width: 8),
                  Text('Predict Best Crop', style: TextStyle(fontSize: 18)),
                ],
              ),
      ),
    );
  }

  Widget _buildResultCard() {
    final cropName = _result!['crop'] ?? 'Unknown';
    final confidence = _result!['confidence'] ?? 0.0;
    final description = _result!['description'] ?? '';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1B5E20), Color(0xFF388E3C)],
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
      child: Column(
        children: [
          const Text('🏆 Recommended Crop',
              style: TextStyle(color: Colors.white70, fontSize: 14)),
          const SizedBox(height: 12),
          Text(
            cropName.toString().toUpperCase(),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 32,
              fontWeight: FontWeight.bold,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              'Confidence: ${(confidence * 100).toStringAsFixed(1)}%',
              style: const TextStyle(color: Colors.white, fontSize: 14),
            ),
          ),
          if (description.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              description.toString(),
              style: const TextStyle(color: Colors.white70, fontSize: 13),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }
}
