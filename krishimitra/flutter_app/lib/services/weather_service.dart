import 'dart:convert';
import 'package:http/http.dart' as http;
import '../utils/api_constants.dart';

class WeatherService {
  final String token;
  WeatherService({required this.token});

  Future<Map<String, dynamic>> getWeather({
    required double latitude,
    required double longitude,
  }) async {
    try {
      final uri = Uri.parse(ApiConstants.weather).replace(queryParameters: {
        'lat': latitude.toString(),
        'lon': longitude.toString(),
      });

      final response = await http.get(
        uri,
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        return {'success': true, 'data': jsonDecode(response.body)};
      } else {
        return {'success': false, 'message': 'Failed to fetch weather'};
      }
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }
}
