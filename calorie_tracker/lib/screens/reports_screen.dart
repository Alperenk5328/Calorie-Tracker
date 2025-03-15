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

  @override
  void initState() {
    super.initState();
    _fetchDailyCalories();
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Raporlar")),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            SizedBox(
              height: 200,
              child: BarChart(
                BarChartData(
                  barGroups: _dailyCalories.keys.map((date) {
                    return BarChartGroupData(
                      x: _dailyCalories.keys.toList().indexWhere((d) => d == date),
                      barRods: [
                        BarChartRodData(
                          toY: _dailyCalories[date]!.toDouble(),
                          color: Colors.blueAccent,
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
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Toplam Kalori (Bugün): $_totalCaloriesToday kcal',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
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
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }
}
