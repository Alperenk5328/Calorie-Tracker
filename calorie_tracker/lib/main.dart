import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:calorie_tracker/services/upload_data.dart'; // Dosyanın yolu doğru olmalı
import 'screens/login_screen.dart';


void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Firebase yapılandırması
  await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey: "AIzaSyAoPfP_t0kJ7xCXUVMR1FB-MfmJNyXeB5Y",
      authDomain: "asdsad-1701f.firebaseapp.com",
      databaseURL: "https://asdsad-1701f-default-rtdb.europe-west1.firebasedatabase.app",
      projectId: "asdsad-1701f",
      storageBucket: "asdsad-1701f.appspot.com",
      messagingSenderId: "108016774940",
      appId: "1:108016774940:web:b849a763bfa6ff9d9294d9",
      measurementId: "G-5ZR9XMBCEE",
    ),
  );

  // Firestore'a JSON verisini yükle
  //await uploadJsonToFirestore(); // İlk açılışta Firestore'a yükleme yapar

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Kalori Takip',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.green,
        scaffoldBackgroundColor: Colors.green[50],
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.green,
          foregroundColor: Colors.white,
        ),
      ),
      home: const LoginScreen(), // Giriş ekranı açılışta gösterilir
    );
  }
}
