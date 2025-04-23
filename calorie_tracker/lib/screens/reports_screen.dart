import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  String _selectedDate = "";
  Map<String, int> _dailyCalories = {};
  int _totalCaloriesToday = 0;
  
  // Kalori hedefi için değişkenler
  int _calorieGoal = 2000; // Varsayılan hedef
  bool _isEditingGoal = false;
  final TextEditingController _goalController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchUserData();
  }

  @override
  void dispose() {
    _goalController.dispose();
    super.dispose();
  }

  // Kullanıcı verileri ve kalori hedefini getiren fonksiyon
  Future<void> _fetchUserData() async {
    await _fetchCalorieGoal();
    await _fetchDailyCalories();
  }

  // Kullanıcının kalori hedefini getiren fonksiyon
  Future<void> _fetchCalorieGoal() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      if (userDoc.exists && userDoc.data()!.containsKey('calorieGoal')) {
        setState(() {
          _calorieGoal = (userDoc.data()!['calorieGoal'] as num).toInt();
          _goalController.text = _calorieGoal.toString();
        });
      }
    } catch (e) {
      print('Kalori hedefi getirilirken hata: $e');
    }
  }

  // Kalori hedefini güncelleyen fonksiyon
  Future<void> _updateCalorieGoal(int newGoal) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .set({'calorieGoal': newGoal}, SetOptions(merge: true));

      setState(() {
        _calorieGoal = newGoal;
        _isEditingGoal = false;
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Kalori hedefi güncellendi')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Hata: $e')),
      );
    }
  }

  Future<void> _fetchDailyCalories() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final snapshot = await FirebaseFirestore.instance
        .collection('user_foods')
        .where('userId', isEqualTo: user.uid)
        .orderBy('timestamp', descending: false) // İndeks gerekli!
        .get();

    Map<String, int> dailyCalories = {};
    int totalCaloriesToday = 0;

    for (var doc in snapshot.docs) {
      final data = doc.data();
      if (!data.containsKey('timestamp') || !data.containsKey('calories')) continue;

      final timestamp = (data['timestamp'] as Timestamp).toDate();
      final date = DateFormat('yyyy-MM-dd').format(timestamp);
      final calories = (data['calories'] as num?)?.toInt() ?? 0;

      dailyCalories[date] = (dailyCalories[date] ?? 0) + calories;

      if (date == DateFormat('yyyy-MM-dd').format(DateTime.now())) {
        totalCaloriesToday += calories;
      }
    }

    setState(() {
      _dailyCalories = dailyCalories;
      _selectedDate = dailyCalories.keys.isNotEmpty 
          ? (dailyCalories.keys.toList()..sort()).last 
          : "";
      _totalCaloriesToday = totalCaloriesToday;
    });
  }

  // Kalori hedefi düzenleme widgetı
  Widget _buildCalorieGoalEditor() {
    if (_isEditingGoal) {
      return Row(
        children: [
          Expanded(
            child: TextField(
              controller: _goalController,
              decoration: const InputDecoration(
                labelText: 'Günlük Kalori Hedefi',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.check),
            onPressed: () {
              final newGoal = int.tryParse(_goalController.text);
              if (newGoal != null && newGoal > 0) {
                _updateCalorieGoal(newGoal);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Geçerli bir değer giriniz')),
                );
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: () {
              setState(() {
                _isEditingGoal = false;
                _goalController.text = _calorieGoal.toString();
              });
            },
          ),
        ],
      );
    } else {
      return Row(
        children: [
          Text(
            'Günlük Kalori Hedefi: $_calorieGoal kcal',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const Spacer(),
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: () {
              setState(() {
                _isEditingGoal = true;
                _goalController.text = _calorieGoal.toString();
              });
            },
          ),
        ],
      );
    }
  }

  // İlerleme çubuğu widgetı
  Widget _buildProgressBar() {
    final double progress = _calorieGoal > 0 
        ? (_totalCaloriesToday / _calorieGoal).clamp(0.0, 1.0)
        : 0.0;
    
    final percentText = (progress * 100).toStringAsFixed(1);
    final isOverGoal = _totalCaloriesToday > _calorieGoal;
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'İlerleme: $_totalCaloriesToday / $_calorieGoal kcal',
              style: const TextStyle(fontSize: 14),
            ),
            Text(
              '%$percentText',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: isOverGoal ? Colors.red : Colors.green,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 15,
            backgroundColor: Colors.grey[300],
            valueColor: AlwaysStoppedAnimation<Color>(
              isOverGoal ? Colors.red : Colors.green,
            ),
          ),
        ),
        if (isOverGoal)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'Günlük hedefinizi ${_totalCaloriesToday - _calorieGoal} kalori aştınız',
              style: const TextStyle(color: Colors.red, fontSize: 12),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Raporlar")),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Kalori hedefi widgetı
            _buildCalorieGoalEditor(),
            const SizedBox(height: 16),
            
            // İlerleme çubuğu
            _buildProgressBar(),
            const SizedBox(height: 24),
            
            const Text(
              'Günlük Kalori Grafiği',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            
            // Grafik
            SizedBox(
              height: 200,
              child: _dailyCalories.isEmpty
                  ? const Center(child: Text('Veri bulunamadı'))
                  : BarChart(
                      BarChartData(
                        barGroups: _dailyCalories.keys.map((date) {
                          return BarChartGroupData(
                            x: _dailyCalories.keys.toList().indexWhere((d) => d == date),
                            barRods: [
                              BarChartRodData(
                                toY: _dailyCalories[date]!.toDouble(),
                                color: _dailyCalories[date]! > _calorieGoal 
                                    ? Colors.redAccent 
                                    : Colors.greenAccent,
                                width: 16,
                                borderRadius: BorderRadius.circular(8),
                              )
                            ],
                            showingTooltipIndicators: [0],
                          );
                        }).toList(),
                        borderData: FlBorderData(show: false),
                        titlesData: FlTitlesData(
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              getTitlesWidget: (value, meta) {
                                String date = _dailyCalories.keys.elementAt(value.toInt());
                                return Text(date.split('-').last);
                              },
                            ),
                          ),
                          leftTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 40,
                              getTitlesWidget: (value, meta) => Text(value.toInt().toString()),
                            ),
                          ),
                          topTitles: AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          rightTitles: AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                        ),
                        gridData: FlGridData(
                          horizontalInterval: 500,
                          drawHorizontalLine: true,
                          drawVerticalLine: false,
                        ),
                        // Hedef çizgisi ekleme
                        extraLinesData: ExtraLinesData(
                          horizontalLines: [
                            HorizontalLine(
                              y: _calorieGoal.toDouble(),
                              color: Colors.blue.withOpacity(0.8),
                              strokeWidth: 2,
                              dashArray: [5, 5],
                              label: HorizontalLineLabel(
                                show: true,
                                alignment: Alignment.topRight,
                                padding: const EdgeInsets.only(right: 5, bottom: 5),
                                style: const TextStyle(
                                  color: Colors.blue,
                                  fontWeight: FontWeight.bold,
                                ),
                                labelResolver: (line) => 'Hedef',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
            ),
            const SizedBox(height: 20),
            
            // Tarih seçici
            DropdownButton<String>(
              value: _dailyCalories.keys.contains(_selectedDate) ? _selectedDate : null,
              hint: const Text("Tarih Seç"),
              isExpanded: true,
              items: _dailyCalories.keys.map((date) {
                return DropdownMenuItem(
                  value: date,
                  child: Text(date),
                );
              }).toList(),
              onChanged: (value) {
                setState(() {
                  _selectedDate = value ?? "";
                });
              },
            ),
          ],
        ),
      ),
    );
  }
}