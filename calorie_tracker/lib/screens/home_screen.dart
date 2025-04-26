import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'reports_screen.dart';
import 'setting_screen.dart';
import 'package:calorie_tracker/services/gemini_service.dart';
import 'package:calorie_tracker/services/fatsecret_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  final List<Widget> _pages = [
    HomeContent(),
    Container(),
    ReportsScreen(),
  ];

  bool _isContainerVisible = false;

  void _onItemTapped(int index) {
    setState(() {
      if (index == 1) return;
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kalori Takip', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => SettingsScreen()),
              );
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          _pages[_selectedIndex],
          Align(
            alignment: Alignment.bottomRight,
            child: AnimatedSwitcher(
              duration: Duration(milliseconds: 300),
              child: _isContainerVisible
                  ? Container(
                      key: ValueKey("chatbotContainer"),
                      width: 300,
                      height: 400,
                      margin: EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.blueGrey[50],
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.2),
                            blurRadius: 10,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Icon(Icons.android, size: 50, color: Colors.blue),
                          const SizedBox(height: 16),
                          Expanded(
                            child: _ChatbotWidget(),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: () {
                              setState(() {
                                _isContainerVisible = false;
                              });
                            },
                            child: Text("Kapat"),
                          ),
                        ],
                      ),
                    )
                  : SizedBox.shrink(),
            ),
          ),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'Ana Sayfa',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.camera_alt),
            label: 'Kamera',
            tooltip: 'Kamera mevcut değil',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bar_chart),
            label: 'Raporlar',
          ),
        ],
        currentIndex: _selectedIndex,
        selectedItemColor: Colors.green,
        unselectedItemColor: Colors.grey,
        onTap: _onItemTapped,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          setState(() {
            _isContainerVisible = !_isContainerVisible;
          });
        },
        child: Icon(Icons.android, size: 30),
      ),
    );
  }
}

class HomeContent extends StatefulWidget {
  @override
  _HomeContentState createState() => _HomeContentState();
}

class _HomeContentState extends State<HomeContent> {
  bool _isLoading = false;

  // Enhanced addFood method to include all nutritional information
  Future<void> _addFood(Map<String, dynamic> food, String mealType) async {
    setState(() => _isLoading = true);
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        // Store comprehensive food data
        await FirebaseFirestore.instance.collection('user_foods').add({
          'userId': user.uid,
          'foodName': food['foodName'],
          'calories': food['calories'],
          'mealType': mealType,
          'timestamp': FieldValue.serverTimestamp(),
          // Additional nutritional information
          'serving': food['serving'] ?? '',
          'servingAmount': food['servingAmount'] ?? '1',
          'servingUnit': food['servingUnit'] ?? '',
          'carbs': food['carbs'] ?? '0',
          'fat': food['fat'] ?? '0',
          'protein': food['protein'] ?? '0',
          'brand': food['brand'] ?? '',
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Hata: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Stream<List<Map<String, dynamic>>> _getFoodsByMealType(String mealType) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return Stream.value([]);

    DateTime now = DateTime.now();
    DateTime todayStart = DateTime(now.year, now.month, now.day);

    return FirebaseFirestore.instance
        .collection('user_foods')
        .where('userId', isEqualTo: user.uid)
        .where('mealType', isEqualTo: mealType)
        .where('timestamp', isGreaterThanOrEqualTo: Timestamp.fromDate(todayStart))
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) {
            final data = doc.data();
            data['id'] = doc.id;
            return data;
          }).toList();
        });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildMealCard("Kahvaltı", Icons.wb_sunny, Colors.amber),
          _buildMealCard("Öğle Yemeği", Icons.lunch_dining, Colors.blue),
          _buildMealCard("Akşam Yemeği", Icons.dinner_dining, Colors.orange),
          _buildMealCard("Aperatifler/Diğer", Icons.fastfood, Colors.purple),
        ],
      ),
    );
  }

  Widget _buildMealCard(String title, IconData icon, Color color) {
    return Card(
      elevation: 5,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      margin: const EdgeInsets.only(bottom: 16),
      child: Column(
        children: [
          ListTile(
            leading: CircleAvatar(
              backgroundColor: color.withOpacity(0.2),
              child: Icon(icon, color: color),
            ),
            title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
            trailing: IconButton(
              icon: const Icon(Icons.add, color: Colors.green),
              onPressed: () => _showFoodDialog(title),
            ),
          ),
          ExpansionTile(
            title: const Text("Yemekler"),
            children: [
              StreamBuilder<List<Map<String, dynamic>>>(
                stream: _getFoodsByMealType(title),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Center(child: Text("Hata: ${snapshot.error}"));
                  }
                  final foods = snapshot.data ?? [];
                  if (foods.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.all(16.0),
                      child: Text("Henüz eklenen bir yemek yok."),
                    );
                  }
                  return ListView.separated(
                    physics: NeverScrollableScrollPhysics(),
                    shrinkWrap: true,
                    itemCount: foods.length,
                    separatorBuilder: (context, index) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final food = foods[index];
                      return FoodListItem(food: food);
                    },
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Enhanced food search dialog with detailed nutritional information
  Future<void> _showFoodDialog(String mealType) async {
    final TextEditingController searchController = TextEditingController();
    final ValueNotifier<String> searchQuery = ValueNotifier<String>("");
    final ValueNotifier<List<Map<String, dynamic>>> searchResults = ValueNotifier<List<Map<String, dynamic>>>([]);
    final ValueNotifier<bool> isLoading = ValueNotifier<bool>(false);

    String capitalizeFirstLetter(String text) {
      if (text.isEmpty) return text;
      return text[0].toUpperCase() + text.substring(1).toLowerCase();
    }

    void _searchFood(String query) async {
      if (query.isEmpty) {
        searchResults.value = [];
        return;
      }

      isLoading.value = true;
      try {
        final results = await FatSecretService.searchFoods(query);
        searchResults.value = results;
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Arama hatası: ${e.toString()}')),
        );
      } finally {
        isLoading.value = false;
      }
    }

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text("$mealType Seç veya Ekle", style: TextStyle(fontWeight: FontWeight.bold)),
          content: Container(
            width: double.maxFinite,
            constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.7),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: searchController,
                  decoration: InputDecoration(
                    labelText: "Yemek Ara",
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onChanged: (value) {
                    String formattedValue = capitalizeFirstLetter(value.trim());
                    searchController.value = TextEditingValue(
                      text: formattedValue,
                      selection: TextSelection.collapsed(offset: formattedValue.length),
                    );
                    searchQuery.value = formattedValue;
                    _searchFood(formattedValue);
                  },
                ),
                const SizedBox(height: 10),
                ValueListenableBuilder<bool>(
                  valueListenable: isLoading,
                  builder: (context, loading, _) {
                    if (loading) {
                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.all(16.0),
                          child: CircularProgressIndicator(),
                        ),
                      );
                    }
                    
                    return ValueListenableBuilder<List<Map<String, dynamic>>>(
                      valueListenable: searchResults,
                      builder: (context, results, _) {
                        if (searchQuery.value.isEmpty) {
                          return const Text("Aramak için bir şeyler yazın");
                        }
                        if (results.isEmpty) {
                          return const Text("Sonuç bulunamadı");
                        }
                        
                        return Flexible(
                          child: ListView.builder(
                            shrinkWrap: true,
                            itemCount: results.length,
                            itemBuilder: (context, index) {
                              final food = results[index];
                              return ListTile(
                                title: Text(food['foodName']),
                                subtitle: Text("${food['calories']} kalori${food['brand'].isNotEmpty ? ' - ${food['brand']}' : ''}"),
                                onTap: () async {
                                  try {
                                    // Show loading indicator
                                    showDialog(
                                      context: context,
                                      barrierDismissible: false,
                                      builder: (context) => Center(child: CircularProgressIndicator()),
                                    );
                                    
                                    // Get detailed information before adding to meals
                                    final foodDetails = await FatSecretService.getFoodDetails(food['id']);
                                    
                                    // Hide loading indicator
                                    Navigator.of(context).pop();
                                    
                                    // Add food with comprehensive details
                                    await _addFood({
                                      'foodName': foodDetails['foodName'],
                                      'calories': int.tryParse(foodDetails['calories'].toString()) ?? 0,
                                      'serving': foodDetails['servingDescription'],
                                      'servingAmount': foodDetails['servingAmount'],
                                      'servingUnit': foodDetails['servingUnit'],
                                      'carbs': foodDetails['carbs'],
                                      'fat': foodDetails['fat'],
                                      'protein': foodDetails['protein'],
                                      'brand': foodDetails['brand'],
                                    }, mealType);
                                    
                                    Navigator.pop(context);
                                  } catch (e) {
                                    // Hide loading indicator if visible
                                    if (Navigator.canPop(context)) {
                                      Navigator.of(context).pop();
                                    }
                                    
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text('Hata: ${e.toString()}')),
                                    );
                                  }
                                },
                              );
                            },
                          ),
                        );
                      },
                    );
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text("İptal"),
            ),
          ],
        );
      },
    );
  }

  Future<void> _signOut() async {
    await FirebaseAuth.instance.signOut();
    if (mounted) {
      Navigator.pushReplacementNamed(context, '/');
    }
  }
}

// New widget for displaying food items with more detailed information
class FoodListItem extends StatelessWidget {
  final Map<String, dynamic> food;
  
  const FoodListItem({Key? key, required this.food}) : super(key: key);
  
  @override
  Widget build(BuildContext context) {
    return ExpansionTile(
      title: Text(food['foodName'] ?? 'İsimsiz Yemek'),
      subtitle: Text("${food['calories']} kalori"),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (food['serving'] != null && food['serving'].toString().isNotEmpty)
                Text("Porsiyon: ${food['serving']}"),
              const SizedBox(height: 8),
              
              // Display macronutrients in row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildNutrientInfo("Karbonhidrat", food['carbs'] ?? '0', "g", Colors.orange),
                  _buildNutrientInfo("Protein", food['protein'] ?? '0', "g", Colors.green),
                  _buildNutrientInfo("Yağ", food['fat'] ?? '0', "g", Colors.red),
                ],
              ),
              
              const SizedBox(height: 16),
              
              // Delete button
              Align(
                alignment: Alignment.centerRight,
                child: ElevatedButton.icon(
                  icon: Icon(Icons.delete, color: Colors.white),
                  label: Text("Sil"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () async {
                    try {
                      await FirebaseFirestore.instance
                          .collection('user_foods')
                          .doc(food['id'])
                          .delete();
                      
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text("${food['foodName']} silindi")),
                      );
                    } catch (e) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text("Hata: Yemek silinemedi - ${e.toString()}")),
                      );
                    }
                  },
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
  
  Widget _buildNutrientInfo(String label, String value, String unit, Color color) {
    return Column(
      children: [
        Container(
          padding: EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.2),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            "$value$unit",
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ),
        SizedBox(height: 4),
        Text(label),
      ],
    );
  }
}

class _ChatbotWidget extends StatefulWidget {
  @override
  __ChatbotWidgetState createState() => __ChatbotWidgetState();
}

class __ChatbotWidgetState extends State<_ChatbotWidget> {
  final TextEditingController _controller = TextEditingController();
  final List<Map<String, String>> _messages = [];
  bool _isLoading = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _sendMessage() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _messages.insert(0, {'role': 'user', 'content': text});
      _controller.clear();
      _isLoading = true;
    });
    try {
      final response = await GeminiService.sendMessage(text);
      setState(() {
        _messages.insert(0, {'role': 'assistant', 'content': response});
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Hata: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            reverse: true,
            itemCount: _messages.length,
            itemBuilder: (context, index) {
              final msg = _messages[index];
              final isUser = msg['role'] == 'user';
              return Align(
                alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  margin: EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isUser ? Colors.green[100] : Colors.blueGrey[100],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(msg['content'] ?? ''),
                ),
              );
            },
          ),
        ),
        Divider(),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                decoration: InputDecoration(
                  hintText: 'Mesajınızı yazın',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ),
            SizedBox(width: 8),
            _isLoading
                ? CircularProgressIndicator()
                : IconButton(
                    icon: Icon(Icons.send),
                    onPressed: _sendMessage,
                  ),
          ],
        ),
      ],
    );
  }
}