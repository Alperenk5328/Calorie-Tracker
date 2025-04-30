import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:calorie_tracker/services/error_service.dart';

class FatSecretService {
  // Backend proxy URL - store this in your .env file
  // Web uygulaması için IP adresi kullanılmalı, localhost değil
  static final String _proxyBaseUrl = dotenv.env['PROXY_BASE_URL'] ?? 'http://127.0.0.1:8000';
  
  // Method to search foods by query
  static Future<List<Map<String, dynamic>>> searchFoods(String query) async {
    try {
      // Make a request to our proxy server instead of directly to FatSecret
      print('API isteği yapılıyor: $_proxyBaseUrl/api/search?query=$query');
      
      // Offline demo data for when server is not available
      final List<Map<String, dynamic>> offlineDemoData = [
        {
          "id": "demo1",
          "foodName": "Elma",
          "brand": "",
          "calories": "52",
          "description": "Calories: 52 kcal",
        },
        {
          "id": "demo2",
          "foodName": "Tavuk Göğsü",
          "brand": "",
          "calories": "165",
          "description": "Calories: 165 kcal",
        },
        {
          "id": "demo3",
          "foodName": "Pilav",
          "brand": "",
          "calories": "130",
          "description": "Calories: 130 kcal",
        }
      ];
      
      // Retry mekanizması ekle
      int maxRetries = 3;
      List<Map<String, dynamic>> results = []; // Varsayılan boş liste
      for (int attempt = 0; attempt < maxRetries; attempt++) {
        try {
          final response = await http.get(
            Uri.parse('$_proxyBaseUrl/api/search?query=$query'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
          ).timeout(
            const Duration(seconds: 8),  // Timeout süresini azalt
            onTimeout: () {
              throw Exception('Bağlantı zaman aşımına uğradı. Lütfen internet bağlantınızı kontrol edin.');
            },
          );
          
          print('API yanıtı alındı: ${response.statusCode}');
          
          if (response.statusCode == 200) {
            // Yanıtı debug için yazdır
            print('API yanıtı: ${response.body.substring(0, response.body.length > 100 ? 100 : response.body.length)}...');
            
            final data = jsonDecode(response.body);
            if (data['results'] != null) {
              return List<Map<String, dynamic>>.from(data['results']);
            }
            return [];
          } else if (response.statusCode == 404) {
            throw Exception('Yemek bulunamadı');
          } else if (response.statusCode >= 500) {
            // Sunucu hatası durumunda tekrar dene
            if (attempt < maxRetries - 1) {
              // Son deneme değilse bekle ve tekrar dene
              await Future.delayed(Duration(seconds: 1));
              continue;
            }
            throw Exception('Sunucu hatası: Lütfen daha sonra tekrar deneyin');
          } else {
            throw Exception('API hatası: ${response.statusCode} - ${response.reasonPhrase}');
          }
        } catch (e) {
          // Son deneme değilse tekrar dene
          if (attempt < maxRetries - 1) {
            await Future.delayed(Duration(seconds: 1));
            continue;
          }
          
          // Tüm denemeler başarısız olursa ve bağlantı hatası ise, demo verileri döndür
          if (e is SocketException || e.toString().contains('SocketException') || 
              e.toString().contains('Failed host lookup') || 
              e.toString().contains('Connection refused') ||
              e.toString().contains('zaman aşımı') ||
              e.toString().contains('XMLHttpRequest error')) {
            print('Bağlantı hatası, demo verileri kullanılıyor: $e');
            // Query'ye göre filtreleme yap
            if (query.isNotEmpty) {
              return offlineDemoData.where((food) => 
                food['foodName'].toString().toLowerCase().contains(query.toLowerCase())
              ).toList();
            }
            return offlineDemoData;
          }
          
          rethrow;
        }
      }
      // Tüm denemeler başarısız olursa boş liste döndür
      return [];
    } catch (e, stackTrace) {
      // Hata servisini kullanarak hata kaydı oluştur
      await ErrorService().logError(e, stackTrace, context: 'searchFoods');
      print('Error searching foods: $e');
      
      // Kullanıcıya daha anlamlı bir hata mesajı göster
      if (e is SocketException || e.toString().contains('SocketException') || 
          e.toString().contains('Failed host lookup') || 
          e.toString().contains('Connection refused') ||
          e.toString().contains('zaman aşımı') ||
          e.toString().contains('XMLHttpRequest error')) {
        throw Exception('Sunucuya bağlanılamadı. Lütfen internet bağlantınızı kontrol edin veya daha sonra tekrar deneyin.');
      }
      
      throw Exception('Yemek araması yapılamadı: $e');
    }
  }
  
  // Method to get food details by ID
  static Future<Map<String, dynamic>> getFoodDetails(String foodId) async {
    try {
      final baseUrl = _proxyBaseUrl;
      print('API isteği yapılıyor: $baseUrl/api/food/$foodId');
      
      // Offline demo data for when server is not available
      final Map<String, Map<String, dynamic>> offlineDemoData = {
        "demo1": {
          "id": "demo1",
          "foodName": "Elma",
          "brand": "",
          "calories": "52",
          "servingDescription": "Orta boy",
          "servingAmount": "1",
          "servingUnit": "adet",
          "carbs": "14",
          "fat": "0.2",
          "protein": "0.3",
        },
        "demo2": {
          "id": "demo2",
          "foodName": "Tavuk Göğsü",
          "brand": "",
          "calories": "165",
          "servingDescription": "Pişmiş",
          "servingAmount": "100",
          "servingUnit": "g",
          "carbs": "0",
          "fat": "3.6",
          "protein": "31",
        },
        "demo3": {
          "id": "demo3",
          "foodName": "Pilav",
          "brand": "",
          "calories": "130",
          "servingDescription": "Pişmiş",
          "servingAmount": "100",
          "servingUnit": "g",
          "carbs": "28",
          "fat": "0.3",
          "protein": "2.7",
        }
      };
      
      // Varsayılan sonuç
      Map<String, dynamic> defaultResult = {
        'foodName': 'Bilinmeyen', 
        'calories': '0', 
        'carbs': '0', 
        'protein': '0', 
        'fat': '0'
      };
      
      // Demo veri varsa onu döndür
      if (foodId.startsWith("demo") && offlineDemoData.containsKey(foodId)) {
        return offlineDemoData[foodId]!;
      }
      
      // Retry mekanizması ekle
      int maxRetries = 3;
      for (int attempt = 0; attempt < maxRetries; attempt++) {
        try {
          final response = await http.get(
            Uri.parse('$baseUrl/api/food/$foodId'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
          ).timeout(
            const Duration(seconds: 8),  // Timeout süresini azalt
            onTimeout: () {
              throw Exception('Bağlantı zaman aşımına uğradı. Lütfen internet bağlantınızı kontrol edin.');
            },
          );
          
          print('API yanıtı alındı: ${response.statusCode}');
          
          if (response.statusCode == 200) {
            // Yanıtı debug için yazdır
            print('API yanıtı: ${response.body.substring(0, response.body.length > 100 ? 100 : response.body.length)}...');
            
            return Map<String, dynamic>.from(jsonDecode(response.body));
          } else if (response.statusCode == 404) {
            throw Exception('Yemek detayları bulunamadı');
          } else if (response.statusCode >= 500) {
            // Sunucu hatası durumunda tekrar dene
            if (attempt < maxRetries - 1) {
              // Son deneme değilse bekle ve tekrar dene
              await Future.delayed(Duration(seconds: 1));
              continue;
            }
            throw Exception('Sunucu hatası: Lütfen daha sonra tekrar deneyin');
          } else {
            throw Exception('API hatası: ${response.statusCode} - ${response.reasonPhrase}');
          }
        } catch (e) {
          // Son deneme değilse tekrar dene
          if (attempt < maxRetries - 1) {
            await Future.delayed(Duration(seconds: 1));
            continue;
          }
          
          // Tüm denemeler başarısız olursa ve bağlantı hatası ise, demo verileri döndür
          if (e is SocketException || e.toString().contains('SocketException') || 
              e.toString().contains('Failed host lookup') || 
              e.toString().contains('Connection refused') ||
              e.toString().contains('zaman aşımı') ||
              e.toString().contains('XMLHttpRequest error')) {
            print('Bağlantı hatası, varsayılan verileri kullanılıyor: $e');
            // FoodId ile eşleşen demo veri varsa onu döndür
            if (offlineDemoData.containsKey(foodId)) {
              return offlineDemoData[foodId]!;
            }
          }
          
          rethrow;
        }
      }
      
      // Tüm denemeler başarısız olursa varsayılan değeri döndür
      return defaultResult;
    } catch (e, stackTrace) {
      // Hata servisini kullanarak hata kaydı oluştur
      await ErrorService().logError(e, stackTrace, context: 'getFoodDetails');
      print('Error getting food details: $e');
      
      // Kullanıcıya daha anlamlı bir hata mesajı göster
      if (e is SocketException || e.toString().contains('SocketException') || 
          e.toString().contains('Failed host lookup') || 
          e.toString().contains('Connection refused') ||
          e.toString().contains('zaman aşımı') ||
          e.toString().contains('XMLHttpRequest error')) {
        throw Exception('Sunucuya bağlanılamadı. Lütfen internet bağlantınızı kontrol edin veya daha sonra tekrar deneyin.');
      }
      
      throw Exception('Yemek detayları alınamadı: $e');
    }
  }
} 