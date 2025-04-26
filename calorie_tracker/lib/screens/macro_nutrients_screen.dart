import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:pie_chart/pie_chart.dart' as pie;
import 'package:calorie_tracker/widgets/daily_nutrition_summary_widget.dart';

class MacroNutrientsScreen extends StatefulWidget {
  const MacroNutrientsScreen({super.key});

  @override
  State<MacroNutrientsScreen> createState() => _MacroNutrientsScreenState();
}

class _MacroNutrientsScreenState extends State<MacroNutrientsScreen> {
  String _selectedDate = "";
  Map<String, double> _dailyCarbs = {};
  Map<String, double> _dailyFat = {};
  Map<String, double> _dailyProtein = {};
  
  // Günlük besin değerleri
  double _totalCarbsToday = 0;
  double _totalFatToday = 0;
  double _totalProteinToday = 0;
  
  // Hedefler için değişkenler
  double _carbGoal = 250.0;
  double _fatGoal = 70.0;
  double _proteinGoal = 100.0;
  
  // Aktif görünüm seçimi
  String _activeView = 'carbs'; // 'carbs', 'fat', 'protein'

  @override
  void initState() {
    super.initState();
    _fetchUserData();
  }

  // Kullanıcı verileri ve hedefleri getiren fonksiyon
  Future<void> _fetchUserData() async {
    await _fetchNutrientGoals();
    await _fetchDailyNutrients();
  }

  // Kullanıcının besin hedeflerini getiren fonksiyon
  Future<void> _fetchNutrientGoals() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      if (userDoc.exists) {
        final data = userDoc.data() ?? {};
        setState(() {
          _carbGoal = (data['carbGoal'] as num?)?.toDouble() ?? 250.0;
          _fatGoal = (data['fatGoal'] as num?)?.toDouble() ?? 70.0;
          _proteinGoal = (data['proteinGoal'] as num?)?.toDouble() ?? 100.0;
        });
      }
    } catch (e) {
      print('Besin hedefi getirilirken hata: $e');
    }
  }

  Future<void> _fetchDailyNutrients() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final snapshot = await FirebaseFirestore.instance
        .collection('user_foods')
        .where('userId', isEqualTo: user.uid)
        .orderBy('timestamp', descending: false)
        .get();

    Map<String, double> dailyCarbs = {};
    Map<String, double> dailyFat = {};
    Map<String, double> dailyProtein = {};
    
    double totalCarbsToday = 0;
    double totalFatToday = 0;
    double totalProteinToday = 0;
    
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());

    for (var doc in snapshot.docs) {
      final data = doc.data();
      if (!data.containsKey('timestamp')) continue;

      final timestamp = (data['timestamp'] as Timestamp).toDate();
      final date = DateFormat('yyyy-MM-dd').format(timestamp);
      
      // Besin değerlerini alıyoruz
      final carbs = data['carbs'] is String 
          ? double.tryParse(data['carbs'] as String) ?? 0.0 
          : (data['carbs'] as num?)?.toDouble() ?? 0.0;
          
      final fat = data['fat'] is String 
          ? double.tryParse(data['fat'] as String) ?? 0.0 
          : (data['fat'] as num?)?.toDouble() ?? 0.0;
          
      final protein = data['protein'] is String 
          ? double.tryParse(data['protein'] as String) ?? 0.0 
          : (data['protein'] as num?)?.toDouble() ?? 0.0;

      // Günlük toplam besin değerlerini hesaplıyoruz
      dailyCarbs[date] = (dailyCarbs[date] ?? 0) + carbs;
      dailyFat[date] = (dailyFat[date] ?? 0) + fat;
      dailyProtein[date] = (dailyProtein[date] ?? 0) + protein;

      // Bugünün değerlerini ayrıca tutuyoruz
      if (date == today) {
        totalCarbsToday += carbs;
        totalFatToday += fat;
        totalProteinToday += protein;
      }
    }

    setState(() {
      _dailyCarbs = dailyCarbs;
      _dailyFat = dailyFat;
      _dailyProtein = dailyProtein;
      
      _selectedDate = dailyCarbs.keys.isNotEmpty 
          ? (dailyCarbs.keys.toList()..sort()).last 
          : today;
          
      _totalCarbsToday = totalCarbsToday;
      _totalFatToday = totalFatToday;
      _totalProteinToday = totalProteinToday;
    });
  }
  
 Widget _buildDailyNutritionSummary() {
  return DailyNutritionSummary(
    totalCalories: 0, // Bu değeri sağlamanız gerekiyor
    calorieGoal: 0, // Bu değeri sağlamanız gerekiyor
    totalCarbs: _totalCarbsToday,
    totalFat: _totalFatToday,
    totalProtein: _totalProteinToday,
    carbGoal: _carbGoal,
    fatGoal: _fatGoal,
    proteinGoal: _proteinGoal,
  );
}

  Widget _buildPieChart() {
    // Bugünün besin değerlerini pasta grafiğinde göster
    final dataMap = <String, double>{
      "Karbonhidrat": _totalCarbsToday,
      "Yağ": _totalFatToday,
      "Protein": _totalProteinToday,
    };

    final colorList = <Color>[
      Colors.blue,
      Colors.yellow,
      Colors.red,
    ];

    return Column(
      children: [
        const Text(
          "Bugünkü Makro Besin Dağılımı",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 20),
        pie.PieChart(
          dataMap: dataMap,
          chartType: pie.ChartType.ring,
          colorList: colorList,
          chartRadius: MediaQuery.of(context).size.width / 2.5,
          legendOptions: const pie.LegendOptions(
            showLegends: true,
            legendPosition: pie.LegendPosition.bottom,
          ),
          chartValuesOptions: const pie.ChartValuesOptions(
            showChartValues: true,
            showChartValuesInPercentage: true,
          ),
        ),
      ],
    );
  }

  Widget _buildProgressBars() {
    // Karbonhidrat, yağ ve protein için ilerleme çubuklarını göster
    return Column(
      children: [
        const Text(
          "Günlük Hedefler",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 15),
        _buildProgressBar("Karbonhidrat", _totalCarbsToday, _carbGoal, Colors.blue),
        const SizedBox(height: 10),
        _buildProgressBar("Yağ", _totalFatToday, _fatGoal, Colors.yellow),
        const SizedBox(height: 10),
        _buildProgressBar("Protein", _totalProteinToday, _proteinGoal, Colors.red),
      ],
    );
  }

  Widget _buildProgressBar(String label, double value, double goal, Color color) {
    final percentage = goal > 0 ? (value / goal).clamp(0.0, 1.0) * 100 : 0.0;
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label),
            Text("${value.toStringAsFixed(1)}g / ${goal.toStringAsFixed(1)}g"),
          ],
        ),
        const SizedBox(height: 5),
        LinearProgressIndicator(
          value: percentage / 100,
          backgroundColor: Colors.grey[300],
          valueColor: AlwaysStoppedAnimation<Color>(color),
          minHeight: 10,
        ),
        Text("${percentage.toStringAsFixed(1)}%", 
          style: const TextStyle(fontSize: 12),
        ),
      ],
    );
  }

  Widget _buildTrendChart() {
    // Seçili makro besinin son 7 günlük trendini gösteren çizgi grafiği
    final today = DateTime.now();
    final dates = List.generate(7, (index) {
      final date = today.subtract(Duration(days: 6 - index));
      return DateFormat('yyyy-MM-dd').format(date);
    });

    List<FlSpot> spots = [];
    String title = "";
    Color lineColor = Colors.blue;
    Map<String, double> dataMap;
    double goalValue = 0.0;

    // Aktif görünüme göre veri seçimi
    switch (_activeView) {
      case 'carbs':
        dataMap = _dailyCarbs;
        title = "Karbonhidrat Trendi";
        lineColor = Colors.blue;
        goalValue = _carbGoal;
        break;
      case 'fat':
        dataMap = _dailyFat;
        title = "Yağ Trendi";
        lineColor = Colors.yellow.shade700;
        goalValue = _fatGoal;
        break;
      case 'protein':
        dataMap = _dailyProtein;
        title = "Protein Trendi";
        lineColor = Colors.red;
        goalValue = _proteinGoal;
        break;
      default:
        dataMap = _dailyCarbs;
        title = "Karbonhidrat Trendi";
        lineColor = Colors.blue;
        goalValue = _carbGoal;
    }

    // Son 7 günlük verileri topla
    for (int i = 0; i < dates.length; i++) {
      final value = dataMap[dates[i]] ?? 0.0;
      spots.add(FlSpot(i.toDouble(), value));
    }

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            Row(
              children: [
                _buildViewToggleButton('carbs', 'Karbonhidrat', Colors.blue),
                _buildViewToggleButton('fat', 'Yağ', Colors.yellow.shade700),
                _buildViewToggleButton('protein', 'Protein', Colors.red),
              ],
            ),
          ],
        ),
        const SizedBox(height: 20),
        SizedBox(
          height: 200,
          child: LineChart(
            LineChartData(
              gridData: FlGridData(show: true),
              titlesData: FlTitlesData(
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: (value, meta) {
                      if (value.toInt() >= 0 && value.toInt() < dates.length) {
                        final dateStr = dates[value.toInt()];
                        final date = DateFormat('yyyy-MM-dd').parse(dateStr);
                        return Padding(
                          padding: const EdgeInsets.only(top: 8.0),
                          child: Text(
                            DateFormat('dd/MM').format(date),
                            style: const TextStyle(fontSize: 10),
                          ),
                        );
                      }
                      return const Text('');
                    },
                  ),
                ),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 40,
                    getTitlesWidget: (value, meta) {
                      return Text(
                        '${value.toInt()}g',
                        style: const TextStyle(fontSize: 10),
                      );
                    },
                  ),
                ),
                topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                rightTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
              ),
              borderData: FlBorderData(show: true),
              lineBarsData: [
                LineChartBarData(
                  spots: spots,
                  isCurved: true,
                  color: lineColor,
                  barWidth: 3,
                  belowBarData: BarAreaData(
                    show: true,
                    color: lineColor.withOpacity(0.3),
                  ),
                  dotData: const FlDotData(show: true),
                ),
                // Hedef çizgisi
                LineChartBarData(
                  spots: [
                    FlSpot(0, goalValue),
                    FlSpot(6, goalValue),
                  ],
                  isCurved: false,
                  color: Colors.grey,
                  barWidth: 1,
                  dotData: const FlDotData(show: false),
                  dashArray: [5, 5],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildViewToggleButton(String view, String label, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4.0),
      child: ElevatedButton(
        onPressed: () {
          setState(() {
            _activeView = view;
          });
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: _activeView == view ? color : Colors.grey.shade300,
          foregroundColor: _activeView == view ? Colors.white : Colors.black,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          minimumSize: const Size(40, 30),
          textStyle: const TextStyle(fontSize: 12),
        ),
        child: Text(label.substring(0, 3)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Makro Besinler'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _fetchDailyNutrients,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _fetchDailyNutrients,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildDailyNutritionSummary(),
              const SizedBox(height: 30),
              _buildPieChart(),
              const SizedBox(height: 30),
              _buildProgressBars(),
              const SizedBox(height: 30),
              _buildTrendChart(),
            ],
          ),
        ),
      ),
    );
  }
}