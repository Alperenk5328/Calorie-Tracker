import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart' show rootBundle;

Future<void> uploadJsonToFirestore() async {
  try {
    // JSON dosyalarını yükle haa
    String jsonString = await rootBundle.loadString('assets/food_and_calories.json');
    List<dynamic> foods = jsonDecode(jsonString);

    for (var food in foods) {
      await FirebaseFirestore.instance.collection('foods').add({
        'foodName': food['Food'],
        'calories': int.tryParse(food['Calories'].split(" ")[0]) ?? 0, // Kalori değerini al
        'serving': food['Serving'],
      });
    }

    print("Veriler Firestore'a yüklendi.");
  } catch (e) {
    print("Hata: $e");
  }
}
