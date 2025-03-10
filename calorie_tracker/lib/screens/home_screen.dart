import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _isLoading = false;

  Future<void> _addBreakfastFood(Map<String, dynamic> food) async {
    setState(() => _isLoading = true);
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        await FirebaseFirestore.instance.collection('user_foods').add({
          'userId': user.uid,
          'foodName': food['foodName'],
          'calories': food['calories'],
          'mealType': "Kahvaltı",
          'timestamp': FieldValue.serverTimestamp(),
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

  Future<void> _addLunchFood(Map<String, dynamic> food) async {
    setState(() => _isLoading = true);
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        await FirebaseFirestore.instance.collection('user_foods').add({
          'userId': user.uid,
          'foodName': food['foodName'],
          'calories': food['calories'],
          'mealType': "Öğle Yemeği",
          'timestamp': FieldValue.serverTimestamp(),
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

  Future<void> _addDinnerFood(Map<String, dynamic> food) async {
    setState(() => _isLoading = true);
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        await FirebaseFirestore.instance.collection('user_foods').add({
          'userId': user.uid,
          'foodName': food['foodName'],
          'calories': food['calories'],
          'mealType': "Akşam Yemeği",
          'timestamp': FieldValue.serverTimestamp(),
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

    return FirebaseFirestore.instance
        .collection('user_foods')
        .where('userId', isEqualTo: user.uid)
        .where('mealType', isEqualTo: mealType)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) {
          try {
            return snapshot.docs.map((doc) {
              final data = doc.data();
              data['id'] = doc.id;
              return data;
            }).toList();
          } catch (e) {
            print('Error mapping food data: $e');
            return [];
          }
        });
  }

  Future<void> _addSnackFood(Map<String, dynamic> food) async {
    setState(() => _isLoading = true);
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        await FirebaseFirestore.instance.collection('user_foods').add({
          'userId': user.uid,
          'foodName': food['foodName'],
          'calories': food['calories'],
          'mealType': "Aperatif",
          'timestamp': FieldValue.serverTimestamp(),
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

  Future<void> _showFoodDialog(String mealType,
      Future<void> Function(Map<String, dynamic>) addFoodFunction) async {
    final TextEditingController searchController = TextEditingController();
    final ValueNotifier<String> searchQuery = ValueNotifier<String>("");

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16)),
          title: Text("$mealType Seç veya Ekle",
              style: TextStyle(fontWeight: FontWeight.bold)),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: searchController,
                  decoration: InputDecoration(
                    labelText: "Yemek Ara",
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  onChanged: (value) => searchQuery.value = value.trim(),
                ),
                const SizedBox(height: 10),
                ValueListenableBuilder<String>(
                  valueListenable: searchQuery,
                  builder: (context, query, _) {
                    if (query.isEmpty) {
                      return const Center(child: Text(
                          "Aramak için bir şeyler yazın"));
                    }
                    return SizedBox(
                      height: 300,
                      child: StreamBuilder<QuerySnapshot>(
                        stream: FirebaseFirestore.instance
                            .collection('foods')
                            .where('foodName', isEqualTo: query)
                            .snapshots(),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return const Center(
                                child: CircularProgressIndicator());
                          }
                          if (snapshot.hasError) {
                            return Center(
                                child: Text('Hata: ${snapshot.error}'));
                          }
                          final foods = snapshot.data?.docs ?? [];
                          if (foods.isEmpty) {
                            return const Center(
                                child: Text("Sonuç bulunamadı."));
                          }
                          return ListView.builder(
                            shrinkWrap: true,
                            itemCount: foods.length,
                            itemBuilder: (context, index) {
                              var food = foods[index].data() as Map<
                                  String,
                                  dynamic>;
                              return Card(
                                elevation: 3,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10)),
                                child: ListTile(
                                  title: Text(
                                      '${food['foodName']} - ${food['calories']} kalori'),
                                  trailing: IconButton(
                                    icon: const Icon(
                                        Icons.add, color: Colors.green),
                                    onPressed: () async {
                                      await addFoodFunction(food);
                                      Navigator.pop(context);
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(content: Text(
                                            "${food['foodName']} eklendi")),
                                      );
                                    },
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    ).then((_) {
      searchController.dispose();
      searchQuery.dispose();
    });
  }

  Future<void> _signOut() async {
    await FirebaseAuth.instance.signOut();
    if (mounted) {
      Navigator.pushReplacementNamed(context, '/');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
            'Kalori Takip', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(icon: const Icon(Icons.logout), onPressed: _signOut),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildMealCard(
              "Kahvaltı", Icons.wb_sunny, Colors.amber, _addBreakfastFood),
          _buildMealCard(
              "Öğle Yemeği", Icons.lunch_dining, Colors.blue, _addLunchFood),
          _buildMealCard("Akşam Yemeği", Icons.dinner_dining, Colors.orange,
              _addDinnerFood),
          _buildMealCard("Aperatifler/Diğer", Icons.fastfood, Colors.purple,
              _addSnackFood),
        ],
      ),
    );
  }

  Widget _buildMealCard(String title, IconData icon, Color color,
      Future<void> Function(Map<String, dynamic>) addFoodFunction) {
    return Card(
      elevation: 5,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Column(
        children: [
          ListTile(
            leading: CircleAvatar(
              backgroundColor: color.withOpacity(0.2),
              child: Icon(icon, color: color),
            ),
            title: Text(
                title, style: const TextStyle(fontWeight: FontWeight.bold)),
            trailing: IconButton(
              icon: const Icon(Icons.add, color: Colors.green),
              onPressed: () => _showFoodDialog(title, addFoodFunction),
            ),
          ),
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
                  padding: EdgeInsets.all(8.0),
                  child: Text("Henüz eklenen bir yemek yok."),
                );
              }
              return Column(
                children: foods.map((food) {
                  return ListTile(
                    title: Text("${food['foodName']}"),
                    subtitle: Text("${food['calories']} kalori"),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () async {
                        try {
                          await FirebaseFirestore.instance
                              .collection('user_foods')
                              .doc(food['id'])
                              .delete();
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text("${food['foodName']} silindi")),
                            );
                          }
                        } catch (e) {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text("Hata: Yemek silinemedi - ${e.toString()}")),
                            );
                          }
                        }
                      },
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}