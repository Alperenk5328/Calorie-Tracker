import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/food_recognition_service.dart';

class FoodRecognitionScreen extends StatefulWidget {
  const FoodRecognitionScreen({Key? key}) : super(key: key);

  @override
  _FoodRecognitionScreenState createState() => _FoodRecognitionScreenState();
}

class _FoodRecognitionScreenState extends State<FoodRecognitionScreen> {
  final FoodRecognitionService _recognitionService = FoodRecognitionService();
  final ImagePicker _picker = ImagePicker();
  XFile? _imageFile;
  bool _isLoading = false;
  Map<String, dynamic>? _foodData;
  String? _errorMessage;

  Future<void> _getImage(ImageSource source) async {
    try {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });

      final XFile? pickedFile = await _picker.pickImage(source: source);
      if (pickedFile == null) {
        setState(() => _isLoading = false);
        return;
      }

      setState(() => _imageFile = pickedFile);
      final result = await _recognitionService.recognizeFoodFromImage(pickedFile);

      if (mounted) {
        setState(() {
          _foodData = result;
          _isLoading = false;
        });
      }
    } catch (e) {
      _showErrorMessage(e.toString());
    }
  }

  void _showErrorMessage(String message) {
    if (mounted) {
      setState(() {
        _errorMessage = message;
        _isLoading = false;
      });
    }
  }

  Widget _buildImagePreview() {
    if (_imageFile == null) {
      return const Center(
        child: Text('Lütfen bir yemek fotoğrafı seçin'),
      );
    }

    return kIsWeb
        ? Image.network(_imageFile!.path)
        : Image.file(File(_imageFile!.path));
  }

  Widget _buildResultsSection() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return Center(
        child: Text(
          'Hata: $_errorMessage',
          style: const TextStyle(color: Colors.red),
        ),
      );
    }

    if (_foodData == null) {
      return const SizedBox.shrink();
    }

    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Tanınan Yemek: ${_foodData!['foodName']}',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text('Güven Oranı: %${_foodData!['confidence'].toStringAsFixed(2)}',
                style: Theme.of(context).textTheme.bodyLarge),
            const SizedBox(height: 8),
            Text('Tahmini Kalori: ${_foodData!['calories']} kcal',
                style: Theme.of(context).textTheme.bodyLarge),
            if (_foodData!['alternatives'].isNotEmpty) ...[
              const SizedBox(height: 16),
              Text('Diğer Olası Yemekler:',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: (_foodData!['alternatives'] as List<String>)
                    .map((food) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Text('• $food'),
                        ))
                    .toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Yemek Tanıma')),
      body: SingleChildScrollView(
        child: Column(
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: Container(
                margin: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: _buildImagePreview(),
                ),
              ),
            ),
            _buildResultsSection(),
          ],
        ),
      ),
      bottomNavigationBar: BottomAppBar(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              ElevatedButton.icon(
                onPressed: _isLoading ? null : () => _getImage(ImageSource.camera),
                icon: const Icon(Icons.camera_alt),
                label: const Text('Fotoğraf Çek'),
              ),
              ElevatedButton.icon(
                onPressed: _isLoading ? null : () => _getImage(ImageSource.gallery),
                icon: const Icon(Icons.photo_library),
                label: const Text('Galeriden Seç'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}