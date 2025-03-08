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

  Future<void> _addFood(Map<String, dynamic> food) async {
    setState(() => _isLoading = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        await FirebaseFirestore.instance.collection('user_foods').add({
          'userId': user.uid,
          'foodName': food['foodName'],
          'calories': food['calories'],
          'timestamp': FieldValue.serverTimestamp(),
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Hata: ${e.toString()}')),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _showFoodDialog() async {
  TextEditingController searchController = TextEditingController();
  ValueNotifier<String> searchQuery = ValueNotifier<String>("");

  showDialog(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: const Text("Yemek Seç veya Ekle"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Arama kutusu
            TextField(
              controller: searchController,
              decoration: const InputDecoration(
                labelText: "Yemek Ara",
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (value) => searchQuery.value = value.toLowerCase(),
            ),
            const SizedBox(height: 10),
            // Arama sonuçlarını gösteren StreamBuilder
            Expanded(
              child: ValueListenableBuilder<String>(
                valueListenable: searchQuery,
                builder: (context, query, _) {
                  return StreamBuilder<QuerySnapshot>(
                    stream: (query.isEmpty)
                        ? FirebaseFirestore.instance.collection('foods').limit(5).snapshots()
                        : FirebaseFirestore.instance
                            .collection('foods')
                            .where('foodName', isGreaterThanOrEqualTo: query)
                            .where('foodName', isLessThan: query + 'z')
                            .snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (snapshot.hasError) {
                        return Center(child: Text('Hata: ${snapshot.error.toString()}'));
                      }
                      final foods = snapshot.data?.docs ?? [];
                      if (foods.isEmpty) {
                        return const Center(child: Text("Sonuç bulunamadı."));
                      }
                      return ListView.builder(
                        itemCount: foods.length,
                        itemBuilder: (context, index) {
                          var food = foods[index].data() as Map<String, dynamic>;
                          return ListTile(
                            title: Text('${food['foodName']} - ${food['calories']} kalori'),
                            trailing: IconButton(
                              icon: _isLoading ? const CircularProgressIndicator() : const Icon(Icons.add),
                              onPressed: () {
                                _addFood(food);
                                Navigator.pop(context);
                              },
                            ),
                          );
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      );
    },
  );
}


  Future<void> _showManualFoodDialog() async {
    final TextEditingController nameController = TextEditingController();
    final TextEditingController calorieController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Manuel Yemek Ekle"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(labelText: "Yemek Adı"),
              ),
              TextField(
                controller: calorieController,
                decoration: const InputDecoration(labelText: "Kalori"),
                keyboardType: TextInputType.number,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("İptal"),
            ),
            TextButton(
              onPressed: () {
                if (nameController.text.isNotEmpty && calorieController.text.isNotEmpty) {
                  _addFood({
                    'foodName': nameController.text,
                    'calories': int.tryParse(calorieController.text) ?? 0,
                  });
                  Navigator.pop(context);
                }
              },
              child: const Text("Ekle"),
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

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kalori Takip'),
        actions: [
          IconButton(icon: const Icon(Icons.logout), onPressed: _signOut),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: ElevatedButton(
              onPressed: _showFoodDialog,
              child: const Text("Yemek Ekle"),
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('user_foods')
                  .where('userId', isEqualTo: user?.uid)
                  .orderBy('timestamp', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(child: Text('Hata: ${snapshot.error.toString()}'));
                }
                final foods = snapshot.data?.docs ?? [];
                if (foods.isEmpty) {
                  return const Center(child: Text('Henüz yemek eklenmemiş'));
                }
                return ListView.builder(
                  itemCount: foods.length,
                  itemBuilder: (context, index) {
                    final food = foods[index].data() as Map<String, dynamic>;
                    return Card(
                      child: ListTile(
                        title: Text('${food['foodName']}'),
                        subtitle: Text('${food['calories']} kalori'),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete),
                          onPressed: () async {
                            await FirebaseFirestore.instance
                                .collection('user_foods')
                                .doc(foods[index].id)
                                .delete();
                          },
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
