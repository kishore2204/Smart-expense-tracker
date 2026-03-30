import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../services/database_service.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  Map<String, double> todaySpending = {};
  Map<String, double> weekSpending = {};
  Map<String, double> monthSpending = {};
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAnalyticsData();
  }

  Future<void> _loadAnalyticsData() async {
    try {
      // Debug: print all transactions
      await DatabaseService.debugPrintAllTransactions();
      
      final today = await DatabaseService.getSpendingByCategory(period: 'today');
      final week = await DatabaseService.getSpendingByCategory(period: 'week');
      final month = await DatabaseService.getSpendingByCategory(period: 'month');

      print('📊 Today Spending: $today');
      print('📊 Week Spending: $week');
      print('📊 Month Spending: $month');

      if (!mounted) return;
      setState(() {
        todaySpending = today;
        weekSpending = week;
        monthSpending = month;
        isLoading = false;
      });
    } catch (e) {
      print('❌ Error loading analytics: $e');
      if (!mounted) return;
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Analytics',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        elevation: 2,
        backgroundColor: const Color(0xFF6D5FA8),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildCategoryChart('Today', todaySpending),
                  const SizedBox(height: 32),
                  _buildCategoryChart('This Week', weekSpending),
                  const SizedBox(height: 32),
                  _buildCategoryChart('This Month', monthSpending),
                  const SizedBox(height: 32),
                ],
              ),
            ),
    );
  }

  Widget _buildCategoryChart(String title, Map<String, double> spending) {
    if (spending.isEmpty) {
      return _emptyStateCard(title);
    }

    final totalSpent = spending.values.fold<double>(0, (a, b) => a + b);
    final categories = spending.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Total: ₹${totalSpent.toStringAsFixed(2)}',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade600,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 24),
            _buildBarChart(categories),
            const SizedBox(height: 24),
            _buildCategoryBreakdown(categories, totalSpent),
          ],
        ),
      ),
    );
  }

  Widget _emptyStateCard(String title) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 32),
            Center(
              child: Text(
                'No expenses for this period',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey.shade400,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBarChart(List<MapEntry<String, double>> categories) {
    // Calculate width based on number of categories (minimum 60 per category, minimum total 300)
    final chartWidth = (categories.length * 80).toDouble().clamp(300.0, double.infinity);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SizedBox(
        width: chartWidth,
        height: 300,
        child: BarChart(
          BarChartData(
            alignment: BarChartAlignment.spaceEvenly,
            maxY: categories.isEmpty ? 100 : categories.first.value * 1.2,
            barGroups: _buildBarGroups(categories),
            titlesData: FlTitlesData(
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  getTitlesWidget: (value, meta) {
                    final index = value.toInt();
                    if (index >= 0 && index < categories.length) {
                      final category = categories[index].key;
                      final display = category.length > 10
                          ? '${category.substring(0, 10)}'
                          : category;
                      return Padding(
                        padding: const EdgeInsets.only(top: 12.0),
                        child: Text(
                          display,
                          style: const TextStyle(fontSize: 10),
                          textAlign: TextAlign.center,
                        ),
                      );
                    }
                    return const Text('');
                  },
                  reservedSize: 60,
                ),
              ),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 50,
                  getTitlesWidget: (value, meta) {
                    return Text(
                      '₹${value.toInt()}',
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
            gridData: const FlGridData(show: true, drawHorizontalLine: true),
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryBreakdown(
    List<MapEntry<String, double>> categories,
    double totalSpent,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Breakdown by Category',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.grey.shade700,
          ),
        ),
        const SizedBox(height: 12),
        ...categories.map((entry) {
          final percentage =
              (entry.value / totalSpent * 100).toStringAsFixed(1);
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    entry.key,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Colors.black87,
                    ),
                  ),
                ),
                Text(
                  '₹${entry.value.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(width: 16),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '$percentage%',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.blue.shade700,
                    ),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ],
    );
  }

  List<BarChartGroupData> _buildBarGroups(
    List<MapEntry<String, double>> categories,
  ) {
    const colors = [
      const Color(0xFF9B88D4),
      Colors.blue,
      Colors.green,
      Colors.orange,
      Colors.purple,
      Colors.pink,
      Colors.red,
      Colors.cyan,
      Colors.indigo,
      Colors.lime,
      Colors.amber,
      Colors.deepOrange,
    ];

    return List.generate(
      categories.length,
      (index) => BarChartGroupData(
        x: index,
        barRods: [
          BarChartRodData(
            toY: categories[index].value,
            color: colors[index % colors.length],
            width: 50,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(6),
              topRight: Radius.circular(6),
            ),
          ),
        ],
        showingTooltipIndicators: [0],
      ),
    );
  }
}
