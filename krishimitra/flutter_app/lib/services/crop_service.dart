import 'dart:convert';
import 'package:http/http.dart' as http;
import '../utils/api_constants.dart';

class CropService {
  final String token;
  CropService({required this.token});

  Future<Map<String, dynamic>> predictCrop({
    required double nitrogen,
    required double phosphorus,
    required double potassium,
    required double ph,
    required double temperature,
    required double humidity,
    required double rainfall,
  }) async {
    try {
      final response = await http.post(
        Uri.parse(ApiConstants.cropPredict),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'N': nitrogen,
          'P': phosphorus,
          'K': potassium,
          'ph': ph,
          'temperature': temperature,
          'humidity': humidity,
          'rainfall': rainfall,
        }),
      );

      if (response.statusCode == 200) {
        return {'success': true, 'data': jsonDecode(response.body)};
      } else {
        final err = jsonDecode(response.body);
        return {'success': false, 'message': err['message'] ?? 'Prediction failed'};
      }
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }
}
