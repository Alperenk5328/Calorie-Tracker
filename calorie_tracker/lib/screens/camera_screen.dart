import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/food_recognition_service.dart';

class CameraScreen extends StatefulWidget {
  const CameraScreen({Key? key}) : super(key: key);

  @override
  _CameraScreenState createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  final FoodRecognitionService _recognitionService = FoodRecognitionService();
  final ImagePicker _picker = ImagePicker();
  
  File? _imageFile;
  bool _isLoading = false;
  List<Map<String, dynamic>> _recognizedFoods = [];
  
  final List<String> _mealTypes = ['Kahvaltı', 'Öğle Yemeği', 'Akşam Yemeği', 'Aperatifler/Diğer'];

  Future<void> _getImage(ImageSource source) async {
    try {
      final pickedFile = await _picker.pickImage(source: source);
      if (pickedFile == null) return;
      
      setState(() {
        _imageFile = File(pickedFile.path);
        _recognizedFoods = [];
        _isLoading = true;
      });
      
      await _analyzeImage();
    } catch (e) {
      _showError(e.toString());
    }
  }

  Future<void> _analyzeImage() async {
    if (_imageFile == null) return;
    try {
      final result = await _recognitionService.recognizeFoodFromImage(XFile(_imageFile!.path));
      setState(() {
        _recognizedFoods = result.entries.map((entry) => {
          'foodName': entry.key,
          'calories': int.tryParse(entry.value['calories'] ?? '0') ?? 0,
        }).toList();
        _isLoading = false;
      });
    } catch (e) {
      _showError(e.toString());
    }
  }

  Future<void> _addFoodToMeal(String mealType, Map<String, dynamic> food) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    await FirebaseFirestore.instance.collection('user_foods').add({
      'userId': user.uid,
      'foodName': food['foodName'],
      'calories': food['calories'],
      'mealType': mealType,
      'timestamp': FieldValue.serverTimestamp(),
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${food['foodName']} $mealType öğününe eklendi')),
    );
  }

  void _showError(String message) {
    setState(() => _isLoading = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Hata: $message')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Yemek Tanıma')),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 20),
            
            // Fotoğraf alanı
            Container(
              height: 250,
              margin: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey[200],
                borderRadius: BorderRadius.circular(16),
              ),
              child: _imageFile != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Image.file(
                        _imageFile!,
                        fit: BoxFit.cover,
                      ),
                    )
                  : const Center(
                      child: Text(
                        'Yemek fotoğrafı çekin veya galeriden seçin',
                        textAlign: TextAlign.center,
                      ),
                    ),
            ),
            
            // Kamera ve galeri butonları
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ElevatedButton.icon(
                  onPressed: () => _getImage(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt),
                  label: const Text('Kamera'),
                ),
                ElevatedButton.icon(
                  onPressed: () => _getImage(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library),
                  label: const Text('Galeri'),
                ),
              ],
            ),
            
            const SizedBox(height: 20),
            
            // Yükleniyor göstergesi
            if (_isLoading)
              const Center(
                child: Column(
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 10),
                    Text('Yemekler analiz ediliyor...'),
                  ],
                ),
              ),
              
            // Tanınan yemekler listesi
            if (_recognizedFoods.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  'Tanınan Yemekler',
                  style: Theme.of(context).textTheme.titleLarge,
                  textAlign: TextAlign.center,
                ),
              ),
              
              ListView.separated(
                shrinkWrap: true,
                physics: NeverScrollableScrollPhysics(),
                itemCount: _recognizedFoods.length,
                separatorBuilder: (context, index) => const Divider(),
                itemBuilder: (context, index) {
                  final food = _recognizedFoods[index];
                  return ListTile(
                    title: Text(food['foodName']),
                    subtitle: Text('${food['calories']} kalori'),
                    trailing: DropdownButton<String>(
                      hint: const Text('Öğün Seç'),
                      value: null,
                      onChanged: (String? value) {
                        if (value != null) {
                          _addFoodToMeal(value, food);
                        }
                      },
                      items: _mealTypes.map<DropdownMenuItem<String>>((String value) {
                        return DropdownMenuItem<String>(
                          value: value,
                          child: Text(value),
                        );
                      }).toList(),
                    ),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}
