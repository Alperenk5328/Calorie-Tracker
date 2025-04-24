import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';

class FatSecretService {
  // Backend proxy URL - store this in your .env file
  static final String _proxyBaseUrl = dotenv.env['PROXY_BASE_URL'] ?? 'http://localhost:8000';
  
  // Method to search foods by query
  static Future<List<Map<String, dynamic>>> searchFoods(String query) async {
    try {
      // Make a request to our proxy server instead of directly to FatSecret
      final response = await http.get(
        Uri.parse('$_proxyBaseUrl/api/search?query=$query'),
        headers: {
          'Content-Type': 'application/json',
        },
      );
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['results'] != null) {
          return List<Map<String, dynamic>>.from(data['results']);
        }
        return [];
      } else {
        throw Exception('Failed to load foods: ${response.statusCode}');
      }
    } catch (e) {
      print('Error searching foods: $e');
      throw Exception('Failed to search foods: $e');
    }
  }
  
  // Method to get food details by ID
  static Future<Map<String, dynamic>> getFoodDetails(String foodId) async {
    try {
      // Make a request to our proxy server instead of directly to FatSecret
      final response = await http.get(
        Uri.parse('$_proxyBaseUrl/api/food/$foodId'),
        headers: {
          'Content-Type': 'application/json',
        },
      );
      
      if (response.statusCode == 200) {
        return Map<String, dynamic>.from(jsonDecode(response.body));
      } else {
        throw Exception('Failed to load food details: ${response.statusCode}');
      }
    } catch (e) {
      print('Error getting food details: $e');
      throw Exception('Failed to get food details: $e');
    }
  }
} 