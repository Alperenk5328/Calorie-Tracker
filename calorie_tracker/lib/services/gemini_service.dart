import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';

class GeminiService {
  static final _apiKey = dotenv.env['GEMINI_API_KEY'];
  static final _projectId = dotenv.env['GEMINI_PROJECT_ID'] ?? 'asdsad-1701f';
  static final _url =
    'https://us-central1-aiplatform.googleapis.com/v1/projects/$_projectId/locations/us-central1/publishers/google/models/chat-bison-001:predict';

  static Future<String> sendMessage(String prompt) async {
    if (_apiKey == null) {
      throw Exception('API key not found in .env');
    }
    final response = await http.post(
      Uri.parse('$_url?key=$_apiKey'),
      headers: {
        'Content-Type': 'application/json; charset=utf-8',
      },
      body: jsonEncode({
        'instances': [{'content': prompt}],
        'parameters': {'temperature': 0.2, 'maxOutputTokens': 1024}
      }),
    );
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['predictions'][0]['content'] as String;
    } else {
      throw Exception('API error: ${response.statusCode}');
    }
  }
}
