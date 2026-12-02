import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../models/enhance_result.dart';

class ApiService {
  // For Android emulator use 10.0.2.2, for real device use your PC's local IP
  static const String _baseUrl = 'http://10.0.2.2:8000';

  static void setBaseUrl(String url) {
    _currentUrl = url;
  }

  static String _currentUrl = _baseUrl;

  static Future<EnhanceResult> enhanceImage(File imageFile) async {
    final uri = Uri.parse('$_currentUrl/api/enhance');
    final request = http.MultipartRequest('POST', uri);
    request.files.add(
      await http.MultipartFile.fromPath('image', imageFile.path),
    );

    final streamedResponse = await request.send().timeout(
      const Duration(seconds: 60),
    );
    final response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode != 200) {
      throw Exception('Enhancement failed: ${response.statusCode}');
    }

    final json = jsonDecode(response.body) as Map<String, dynamic>;
    if (json.containsKey('error')) {
      throw Exception(json['error']);
    }

    return EnhanceResult.fromJson(json);
  }

  static Future<bool> checkHealth() async {
    try {
      final response = await http
          .get(Uri.parse('$_currentUrl/'))
          .timeout(const Duration(seconds: 5));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}
