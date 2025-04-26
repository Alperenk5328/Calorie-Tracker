import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:calorie_tracker/screens/macro_nutrients_screen.dart';
import 'package:calorie_tracker/widgets/daily_nutrition_summary_widget.dart';


class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  Widget _buildDailyNutritionSummary() {
    return DailyNutritionSummary(
      totalCalories: _totalCaloriesToday,
      calorieGoal: _calorieGoal,
      totalCarbs: _totalCarbsToday,
      carbGoal: _carbGoal,
      totalFat: _totalFatToday,
      fatGoal: _fatGoal,
      totalProtein: _totalProteinToday,
      proteinGoal: _proteinGoal,
    );
  }
  
  String _selectedDate = "";
  Map<String, int> _dailyCalories = {};
  Map<String, double> _dailyCarbs = {};
  Map<String, double> _dailyFat = {};
  Map<String, double> _dailyProtein = {};
  
  // Günlük besin değerleri
  int _totalCaloriesToday = 0;
  double _totalCarbsToday = 0;
  double _totalFatToday = 0;
  double _totalProteinToday = 0;
  
  // Hedefler için değişkenler
  int _calorieGoal = 2000;
  double _carbGoal = 250.0;
  double _fatGoal = 70.0;
  double _proteinGoal = 100.0;
  
  bool _isEditingGoal = false;
  final TextEditingController _calorieController = TextEditingController();
  final TextEditingController _carbController = TextEditingController();
  final TextEditingController _fatController = TextEditingController();
  final TextEditingController _proteinController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchUserData();
  }

  @override
  void dispose() {
    _calorieController.dispose();
    _carbController.dispose();
    _fatController.dispose();
    _proteinController.dispose();
    super.dispose();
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
          _calorieGoal = (data['calorieGoal'] as num?)?.toInt() ?? 2000;
          _carbGoal = (data['carbGoal'] as num?)?.toDouble() ?? 250.0;
          _fatGoal = (data['fatGoal'] as num?)?.toDouble() ?? 70.0;
          _proteinGoal = (data['proteinGoal'] as num?)?.toDouble() ?? 100.0;
          
          _calorieController.text = _calorieGoal.toString();
          _carbController.text = _carbGoal.toString();
          _fatController.text = _fatGoal.toString();
          _proteinController.text = _proteinGoal.toString();
        });
      }
    } catch (e) {
      print('Besin hedefi getirilirken hata: $e');
    }
  }

  // Besin hedeflerini güncelleyen fonksiyon
  Future<void> _updateNutrientGoals() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final calorie = int.tryParse(_calorieController.text);
      final carb = double.tryParse(_carbController.text);
      final fat = double.tryParse(_fatController.text);
      final protein = double.tryParse(_proteinController.text);
      
      if (calorie == null || carb == null || fat == null || protein == null ||
          calorie <= 0 || carb <= 0 || fat <= 0 || protein <= 0) {
        throw Exception('Tüm değerler pozitif olmalıdır');
      }
      
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .set({
            'calorieGoal': calorie,
            'carbGoal': carb,
            'fatGoal': fat,
            'proteinGoal': protein,
          }, SetOptions(merge: true));

      setState(() {
        _calorieGoal = calorie;
        _carbGoal = carb;
        _fatGoal = fat;
        _proteinGoal = protein;
        _isEditingGoal = false;
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Beslenme hedefleri güncellendi')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Hata: $e')),
      );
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

    Map<String, int> dailyCalories = {};
    Map<String, double> dailyCarbs = {};
    Map<String, double> dailyFat = {};
    Map<String, double> dailyProtein = {};
    
    int totalCaloriesToday = 0;
    double totalCarbsToday = 0;
    double totalFatToday = 0;
    double totalProteinToday = 0;
    
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());

    for (var doc in snapshot.docs) {
      final data = doc.data();
      final timestamp = (data['timestamp'] as Timestamp).toDate();
      final dateString = DateFormat('yyyy-MM-dd').format(timestamp);
      
      // Fix the type conversion by properly handling string values
      final calories = data['calories'] is String 
          ? int.tryParse(data['calories'] as String) ?? 0 
          : (data['calories'] as num?)?.toInt() ?? 0;
          
      final carbs = data['carbs'] is String 
          ? double.tryParse(data['carbs'] as String) ?? 0.0 
          : (data['carbs'] as num?)?.toDouble() ?? 0.0;
          
      final fat = data['fat'] is String 
          ? double.tryParse(data['fat'] as String) ?? 0.0 
          : (data['fat'] as num?)?.toDouble() ?? 0.0;
          
      final protein = data['protein'] is String 
          ? double.tryParse(data['protein'] as String) ?? 0.0 
          : (data['protein'] as num?)?.toDouble() ?? 0.0;
      
      // Günlük toplam veriler
      if (!dailyCalories.containsKey(dateString)) {
        dailyCalories[dateString] = 0;
        dailyCarbs[dateString] = 0.0;
        dailyFat[dateString] = 0.0;
        dailyProtein[dateString] = 0.0;
      }
      
      dailyCalories[dateString] = (dailyCalories[dateString] ?? 0) + calories;
      dailyCarbs[dateString] = (dailyCarbs[dateString] ?? 0.0) + carbs;
      dailyFat[dateString] = (dailyFat[dateString] ?? 0.0) + fat;
      dailyProtein[dateString] = (dailyProtein[dateString] ?? 0.0) + protein;
      
      // Bugünkü değerler
      if (dateString == today) {
        totalCaloriesToday += calories;
        totalCarbsToday += carbs;
        totalFatToday += fat;
        totalProteinToday += protein;
      }
    }

    setState(() {
      _dailyCalories = dailyCalories;
      _dailyCarbs = dailyCarbs;
      _dailyFat = dailyFat;
      _dailyProtein = dailyProtein;
      
      _totalCaloriesToday = totalCaloriesToday;
      _totalCarbsToday = totalCarbsToday;
      _totalFatToday = totalFatToday;
      _totalProteinToday = totalProteinToday;
      
      // Son 7 gün için tarih seçimini ayarla
      if (_dailyCalories.isNotEmpty && _selectedDate.isEmpty) {
        _selectedDate = _dailyCalories.keys.last;
      }
    });
  }

  // Grafik gösterimi için son 7 günlük verileri hazırlama
  List<FlSpot> _getCalorieSpots() {
    final List<String> last7Days = [];
    for (int i = 6; i >= 0; i--) {
      final date = DateTime.now().subtract(Duration(days: i));
      last7Days.add(DateFormat('yyyy-MM-dd').format(date));
    }
    
    final spots = <FlSpot>[];
    for (int i = 0; i < last7Days.length; i++) {
      final date = last7Days[i];
      final calories = _dailyCalories[date] ?? 0;
      spots.add(FlSpot(i.toDouble(), calories.toDouble()));
    }
    return spots;
  }

  // Son 7 günlük tarihleri bottom title olarak gösterme
  Widget _bottomTitleWidgets(double value, TitleMeta meta) {
    final now = DateTime.now();
    final date = now.subtract(Duration(days: 6 - value.toInt()));
    final text = DateFormat('dd/MM').format(date);
    
    return SideTitleWidget(
      axisSide: meta.axisSide,
      space: 8,
      child: Text(text, style: TextStyle(fontSize: 10)),
    );
  }

  Widget _buildDailyNutrientChart() {
    return Container(
      height: 200,
      padding: const EdgeInsets.all(8),
      child: LineChart(
        LineChartData(
          lineBarsData: [
            LineChartBarData(
              spots: _getCalorieSpots(),
              isCurved: true,
              color: Colors.red,
              barWidth: 3,
              dotData: FlDotData(show: true),
            ),
          ],
          titlesData: FlTitlesData(
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: _bottomTitleWidgets,
                reservedSize: 30,
              ),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 40,
              ),
            ),
            topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          gridData: FlGridData(
            show: true,
            drawHorizontalLine: true,
            drawVerticalLine: false,
          ),
          borderData: FlBorderData(show: true),
        ),
      ),
    );
  }

  Widget _buildNutrientProgressBar(String label, double current, double goal, Color color) {
    final percent = goal > 0 ? (current / goal).clamp(0.0, 1.0) : 0.0;
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label),
            Text('${current.toStringAsFixed(1)}/${goal.toStringAsFixed(1)}g'),
          ],
        ),
        const SizedBox(height: 4),
        LinearProgressIndicator(
          value: percent,
          backgroundColor: Colors.grey[300],
          valueColor: AlwaysStoppedAnimation<Color>(color),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _buildEditGoalsForm() {
    return Card(
      margin: const EdgeInsets.all(8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Beslenme Hedeflerini Düzenle',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _calorieController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Kalori Hedefi (kcal)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _carbController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Karbonhidrat Hedefi (g)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _fatController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Yağ Hedefi (g)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _proteinController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Protein Hedefi (g)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () {
                    setState(() {
                      _isEditingGoal = false;
                    });
                  },
                  child: const Text('İptal'),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _updateNutrientGoals,
                  child: const Text('Kaydet'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTodayNutrientSummary() {
    return Card(
      margin: const EdgeInsets.all(8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Bugünkü Beslenme Özeti',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Row(
                  children: [
                    // Add this button to navigate to MacroNutrientsScreen
                    IconButton(
                      icon: const Icon(Icons.assessment),
                      tooltip: 'Makro Besinler',
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const MacroNutrientsScreen(),
                          ),
                        );
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit),
                      onPressed: () {
                        setState(() {
                          _isEditingGoal = true;
                        });
                      },
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Kalori:'),
                Text(
                  '$_totalCaloriesToday/$_calorieGoal kcal',
                  style: TextStyle(
                    color: _totalCaloriesToday > _calorieGoal ? Colors.red : Colors.green,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildNutrientProgressBar('Karbonhidrat', _totalCarbsToday, _carbGoal, Colors.blue),
            _buildNutrientProgressBar('Yağ', _totalFatToday, _fatGoal, Colors.orange),
            _buildNutrientProgressBar('Protein', _totalProteinToday, _proteinGoal, Colors.purple),
          ],
        ),
      ),
    );
  }

  Widget _buildWeeklyOverview() {
    return Card(
      margin: const EdgeInsets.all(8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Haftalık Kalori Takibi',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            _buildDailyNutrientChart(),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
  title: Row(
    children: [
      const Text("Beslenme Raporları"),
      const SizedBox(width: 20), // Başlık ile buton arasında boşluk
      TextButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const MacroNutrientsScreen(),
            ),
          );
        },
        style: TextButton.styleFrom(
          foregroundColor: Colors.white, // Buton yazı rengi
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
        ),
        child: const Text("Makro Besinler"),
      ),
    ],
  ),
  backgroundColor: Colors.green, // Fotoğraftaki gibi yeşil
),
      body: RefreshIndicator(
        onRefresh: _fetchDailyNutrients,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_isEditingGoal)
                _buildEditGoalsForm()
              else
                _buildTodayNutrientSummary(),
              _buildWeeklyOverview(),
              const SizedBox(height: 16),
              Text(
                'Besin Değerleri Dağılımı',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              AspectRatio(
                aspectRatio: 1.5,
                child: PieChart(
                  PieChartData(
                    sectionsSpace: 0,
                    centerSpaceRadius: 40,
                    sections: [
                      PieChartSectionData(
                        color: Colors.blue,
                        value: _totalCarbsToday * 4, // 1g karbonhidrat = 4 kalori
                        title: 'Karb',
                        radius: 50,
                        titleStyle: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      PieChartSectionData(
                        color: Colors.orange,
                        value: _totalFatToday * 9, // 1g yağ = 9 kalori
                        title: 'Yağ',
                        radius: 50,
                        titleStyle: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      PieChartSectionData(
                        color: Colors.purple,
                        value: _totalProteinToday * 4, // 1g protein = 4 kalori
                        title: 'Protein',
                        radius: 50,
                        titleStyle: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Add the daily nutrition summary at the end
              const SizedBox(height: 16),
              _buildDailyNutritionSummary(),
            ],
          ),
        ),
      ),
    );
  }
}