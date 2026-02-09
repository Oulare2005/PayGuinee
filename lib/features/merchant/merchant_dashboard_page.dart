import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../../data/db/app_database.dart';

/// Tableau de bord marchand avec statistiques
class MerchantDashboardPage extends StatefulWidget {
  const MerchantDashboardPage({super.key});

  @override
  State<MerchantDashboardPage> createState() => _MerchantDashboardPageState();
}

class _MerchantDashboardPageState extends State<MerchantDashboardPage> {
  String _selectedPeriod = 'week';
  bool _isLoading = true;
  MerchantStats? _stats;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    setState(() => _isLoading = true);
    try {
      // Simuler le chargement des stats (a remplacer par vraies donnees)
      await Future.delayed(const Duration(milliseconds: 500));
      _stats = await _fetchStats(_selectedPeriod);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<MerchantStats> _fetchStats(String period) async {
    // TODO: Recuperer les vraies stats depuis la DB
    // Pour l'instant, donnees de demonstration
    return MerchantStats(
      totalRevenue: 15750000,
      transactionCount: 127,
      averageTransaction: 124016,
      growthPercent: 12.5,
      dailyData: [
        DailyStats(date: DateTime.now().subtract(const Duration(days: 6)), amount: 1500000, count: 15),
        DailyStats(date: DateTime.now().subtract(const Duration(days: 5)), amount: 2200000, count: 22),
        DailyStats(date: DateTime.now().subtract(const Duration(days: 4)), amount: 1800000, count: 18),
        DailyStats(date: DateTime.now().subtract(const Duration(days: 3)), amount: 2500000, count: 25),
        DailyStats(date: DateTime.now().subtract(const Duration(days: 2)), amount: 3100000, count: 20),
        DailyStats(date: DateTime.now().subtract(const Duration(days: 1)), amount: 2450000, count: 17),
        DailyStats(date: DateTime.now(), amount: 2200000, count: 10),
      ],
      topProducts: [
        ProductStat(name: 'Boissons', amount: 4500000, count: 45),
        ProductStat(name: 'Alimentation', amount: 3200000, count: 32),
        ProductStat(name: 'Telephonie', amount: 2800000, count: 20),
        ProductStat(name: 'Divers', amount: 5250000, count: 30),
      ],
      paymentMethods: [
        PaymentMethodStat(name: 'Orange Money', amount: 9500000, percent: 60.3),
        PaymentMethodStat(name: 'MTN MoMo', amount: 4725000, percent: 30.0),
        PaymentMethodStat(name: 'Wave', amount: 1525000, percent: 9.7),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tableau de bord'),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.calendar_today),
            onSelected: (value) {
              setState(() => _selectedPeriod = value);
              _loadStats();
            },
            itemBuilder: (context) => [
              const PopupMenuItem(value: 'today', child: Text('Aujourd\'hui')),
              const PopupMenuItem(value: 'week', child: Text('Cette semaine')),
              const PopupMenuItem(value: 'month', child: Text('Ce mois')),
              const PopupMenuItem(value: 'year', child: Text('Cette annee')),
            ],
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadStats,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Cartes de statistiques
                    _buildStatCards(),
                    const SizedBox(height: 24),

                    // Graphique des ventes
                    _buildSalesChart(),
                    const SizedBox(height: 24),

                    // Repartition par mode de paiement
                    _buildPaymentMethodsChart(),
                    const SizedBox(height: 24),

                    // Top produits
                    _buildTopProducts(),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildStatCards() {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.5,
      children: [
        _StatCard(
          title: 'Chiffre d\'affaires',
          value: _formatAmount(_stats!.totalRevenue),
          subtitle: 'GNF',
          icon: Icons.account_balance_wallet,
          color: Colors.green,
          trend: _stats!.growthPercent,
        ),
        _StatCard(
          title: 'Transactions',
          value: _stats!.transactionCount.toString(),
          subtitle: 'cette periode',
          icon: Icons.receipt_long,
          color: Colors.blue,
        ),
        _StatCard(
          title: 'Panier moyen',
          value: _formatAmount(_stats!.averageTransaction),
          subtitle: 'GNF',
          icon: Icons.shopping_cart,
          color: Colors.orange,
        ),
        _StatCard(
          title: 'Croissance',
          value: '${_stats!.growthPercent > 0 ? '+' : ''}${_stats!.growthPercent.toStringAsFixed(1)}%',
          subtitle: 'vs periode precedente',
          icon: Icons.trending_up,
          color: _stats!.growthPercent >= 0 ? Colors.teal : Colors.red,
        ),
      ],
    );
  }

  Widget _buildSalesChart() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.shade200,
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Evolution des ventes',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 200,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: _stats!.dailyData.map((e) => e.amount.toDouble()).reduce((a, b) => a > b ? a : b) * 1.2,
                barTouchData: BarTouchData(
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      return BarTooltipItem(
                        '${_formatAmount(_stats!.dailyData[groupIndex].amount)} GNF',
                        const TextStyle(color: Colors.white),
                      );
                    },
                  ),
                ),
                titlesData: FlTitlesData(
                  show: true,
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        final index = value.toInt();
                        if (index >= 0 && index < _stats!.dailyData.length) {
                          return Text(
                            DateFormat('E').format(_stats!.dailyData[index].date).substring(0, 2),
                            style: const TextStyle(fontSize: 12),
                          );
                        }
                        return const Text('');
                      },
                    ),
                  ),
                  leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                borderData: FlBorderData(show: false),
                barGroups: _stats!.dailyData.asMap().entries.map((entry) {
                  return BarChartGroupData(
                    x: entry.key,
                    barRods: [
                      BarChartRodData(
                        toY: entry.value.amount.toDouble(),
                        color: Colors.green,
                        width: 20,
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentMethodsChart() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.shade200,
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Modes de paiement',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              SizedBox(
                width: 120,
                height: 120,
                child: PieChart(
                  PieChartData(
                    sections: _stats!.paymentMethods.asMap().entries.map((entry) {
                      final colors = [Colors.orange, Colors.yellow.shade700, Colors.blue];
                      return PieChartSectionData(
                        value: entry.value.percent,
                        color: colors[entry.key % colors.length],
                        title: '${entry.value.percent.toStringAsFixed(0)}%',
                        titleStyle: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                        radius: 50,
                      );
                    }).toList(),
                    sectionsSpace: 2,
                    centerSpaceRadius: 0,
                  ),
                ),
              ),
              const SizedBox(width: 24),
              Expanded(
                child: Column(
                  children: _stats!.paymentMethods.asMap().entries.map((entry) {
                    final colors = [Colors.orange, Colors.yellow.shade700, Colors.blue];
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              color: colors[entry.key % colors.length],
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(child: Text(entry.value.name)),
                          Text(
                            '${entry.value.percent.toStringAsFixed(1)}%',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTopProducts() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.shade200,
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Top Categories',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          ..._stats!.topProducts.map((product) {
            final maxAmount = _stats!.topProducts.map((e) => e.amount).reduce((a, b) => a > b ? a : b);
            final percent = product.amount / maxAmount;
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(product.name),
                      Text(
                        '${_formatAmount(product.amount)} GNF',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  LinearProgressIndicator(
                    value: percent,
                    backgroundColor: Colors.grey.shade200,
                    valueColor: AlwaysStoppedAnimation(Colors.green.shade400),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  String _formatAmount(int amount) {
    return amount.toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (match) => '${match.group(1)} ',
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;
  final double? trend;

  const _StatCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.color,
    this.trend,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.shade200,
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, color: color, size: 24),
              if (trend != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: trend! >= 0 ? Colors.green.shade50 : Colors.red.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        trend! >= 0 ? Icons.arrow_upward : Icons.arrow_downward,
                        size: 12,
                        color: trend! >= 0 ? Colors.green : Colors.red,
                      ),
                      Text(
                        '${trend!.abs().toStringAsFixed(1)}%',
                        style: TextStyle(
                          fontSize: 10,
                          color: trend! >= 0 ? Colors.green : Colors.red,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade600,
            ),
          ),
        ],
      ),
    );
  }
}

// Modeles de donnees
class MerchantStats {
  final int totalRevenue;
  final int transactionCount;
  final int averageTransaction;
  final double growthPercent;
  final List<DailyStats> dailyData;
  final List<ProductStat> topProducts;
  final List<PaymentMethodStat> paymentMethods;

  MerchantStats({
    required this.totalRevenue,
    required this.transactionCount,
    required this.averageTransaction,
    required this.growthPercent,
    required this.dailyData,
    required this.topProducts,
    required this.paymentMethods,
  });
}

class DailyStats {
  final DateTime date;
  final int amount;
  final int count;

  DailyStats({required this.date, required this.amount, required this.count});
}

class ProductStat {
  final String name;
  final int amount;
  final int count;

  ProductStat({required this.name, required this.amount, required this.count});
}

class PaymentMethodStat {
  final String name;
  final int amount;
  final double percent;

  PaymentMethodStat({required this.name, required this.amount, required this.percent});
}
