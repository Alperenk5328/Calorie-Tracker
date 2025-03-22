import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

class FoodRecognitionService {
  static const String _apiKey = '35aa187f292041f8bf2d693259fd1caa';
  static const String _apiUrl = 'https://api.clarifai.com/v2/models/food-item-recognition/outputs';

  Future<Map<String, dynamic>> recognizeFoodFromImage(XFile imageFile) async {
  try {
    if (kIsWeb) {
      throw Exception('Web platformu şu anda desteklenmiyor. Lütfen mobil uygulamayı kullanın.');
    }

    final bytes = await File(imageFile.path).readAsBytes();
    final base64Image = base64Encode(bytes);

    final headers = {
      'Authorization': 'Key $_apiKey', // API anahtarını güvenli saklamayı düşün!
      'Content-Type': 'application/json',
    };

    final body = jsonEncode({
      "inputs": [
        {
          "data": {
            "image": {"base64": base64Image}
          }
        }
      ]
    });

    final response = await http.post(Uri.parse(_apiUrl), headers: headers, body: body);

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return _processApiResponse(data);
    } else {
      throw Exception('API yanıt hatası: ${response.statusCode}, Mesaj: ${response.body}');
    }
  } catch (e) {
    debugPrint("Hata oluştu: $e");
    return {'error': 'Yemek tanıma işlemi başarısız oldu: $e'};
  }
}


  Map<String, dynamic> _processApiResponse(Map<String, dynamic> apiResponse) {
  try {
    if (!apiResponse.containsKey('outputs') ||
        apiResponse['outputs'].isEmpty ||
        !apiResponse['outputs'][0].containsKey('data') ||
        !apiResponse['outputs'][0]['data'].containsKey('concepts')) {
      throw Exception('Geçersiz API yanıtı');
    }

    final concepts = apiResponse['outputs'][0]['data']['concepts'] as List;
    if (concepts.isEmpty) {
      throw Exception('API yanıtında yemek bulunamadı');
    }

    final topConcept = concepts.first;
    final foodName = topConcept['name'] as String;

    final calorieEstimates = {
      'elma': 95, 'muz': 105, 'portakal': 62, 'ekmek': 265, 'pilav': 205,
      'makarna': 158, 'tavuk': 165, 'salata': 100, 'pizza': 285, 'hamburger': 354,
      'apple': 95, 'banana': 105, 'orange': 62, 'bread': 265, 'rice': 205,
      'pasta': 158, 'chicken': 165, 'salad': 100, 'sandwich': 250, 'soup': 120,
    };

    return {
      'foodName': foodName,
      'confidence': (topConcept['value'] as double) * 100,
      'calories': calorieEstimates[foodName.toLowerCase()] ?? 200,
      'alternatives': concepts.length > 1
          ? concepts.skip(1).map((c) => c['name'] as String).toList()
          : [],
    };
  } catch (e) {
    debugPrint("Yanıt işlenirken hata oluştu: $e");
    return {'error': 'API yanıtı işlenirken hata oluştu: $e'};
  }
}

}