class ApiConstants {
  // Change this to your Flask server IP/domain
  static const String baseUrl = "http://172.77.0.167:5000/api";
  // Auth Endpoints
  static const String register = "$baseUrl/auth/register";
  static const String login = "$baseUrl/auth/login";
  static const String logout = '$baseUrl/auth/logout';

  // Crop Recommendation
  static const String cropPredict = '$baseUrl/crop/predict';

  // Disease Detection
  static const String diseaseDetect = '$baseUrl/disease/detect';

  // Weather
  static const String weather = '$baseUrl/weather';

  // Chatbot
  static const String chatbot = '$baseUrl/chatbot/message';

  // Admin
  static const String adminUsers = '$baseUrl/admin/users';
  static const String adminStats = '$baseUrl/admin/stats';

  // OpenWeather API Key (also used in backend)
  static const String weatherApiKey = 'YOUR_OPENWEATHER_API_KEY';
}
