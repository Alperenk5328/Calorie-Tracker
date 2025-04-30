import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';

class GeminiService {
  static final _apiKey = dotenv.env['GEMINI_API_KEY'];
  static final _projectId = dotenv.env['GEMINI_PROJECT_ID'] ?? 'asdsad-1701f';
  static final _url =
    'https://us-central1-aiplatform.googleapis.com/v1/projects/$_projectId/locations/us-central1/publishers/google/models/chat-bison-001:predict';

  static Future<String> sendMessage(String prompt) async {
    final apiKey = dotenv.env['GEMINI_API_KEY'];
    final projectId = dotenv.env['GEMINI_PROJECT_ID'] ?? 'asdsad-1701f';
    
    if (apiKey == null || apiKey.isEmpty) {
      throw Exception('API anahtarı bulunamadı. Lütfen .env dosyasını kontrol edin.');
    }
    
    try {
      final response = await http.post(
        Uri.parse('$_url?key=$apiKey'),
        headers: {
          'Content-Type': 'application/json; charset=utf-8',
        },
        body: jsonEncode({
          'instances': [{'content': prompt}],
          'parameters': {'temperature': 0.2, 'maxOutputTokens': 1024}
        }),
      ).timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          throw Exception('Bağlantı zaman aşımına uğradı. Lütfen internet bağlantınızı kontrol edin.');
        },
      );
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['predictions'] == null || data['predictions'].isEmpty) {
          throw Exception('API geçerli bir yanıt döndürmedi');
        }
        return data['predictions'][0]['content'] as String;
      } else if (response.statusCode == 400) {
        throw Exception('Geçersiz istek: Lütfen daha kısa bir mesaj deneyin');
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        throw Exception('Yetkilendirme hatası: API anahtarınız geçersiz olabilir');
      } else if (response.statusCode >= 500) {
        throw Exception('Sunucu hatası: Lütfen daha sonra tekrar deneyin');
      } else {
        throw Exception('API hatası: ${response.statusCode} - ${response.body}');
      }
    } catch (e) {
      if (e.toString().contains('zaman aşımı') || e.toString().contains('timeout')) {
        throw Exception('Bağlantı zaman aşımına uğradı. Lütfen internet bağlantınızı kontrol edin.');
      }
      throw Exception('Gemini API hatası: ${e.toString()}');
    }
  }
}
