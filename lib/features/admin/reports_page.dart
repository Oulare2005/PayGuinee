import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

/// Page des rapports et analyses
class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  String _selectedPeriod = 'month';
  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Period selector
          Row(
            children: [
              const Text('Periode:', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(width: 12),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'week', label: Text('Semaine')),
                  ButtonSegment(value: 'month', label: Text('Mois')),
                  ButtonSegment(value: 'year', label: Text('Annee')),
                ],
                selected: {_selectedPeriod},
                onSelectionChanged: (selected) => setState(() => _selectedPeriod = selected.first),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Quick stats
          _buildQuickStats(),
          const SizedBox(height: 24),

          // Revenue chart
          _buildRevenueChart(),
          const SizedBox(height: 24),

          // Transactions by provider
          _buildProviderChart(),
          const SizedBox(height: 24),

          // Export section
          _buildExportSection(),
          const SizedBox(height: 24),

          // Reports list
          _buildReportsList(),
        ],
      ),
    );
  }

  Widget _buildQuickStats() {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.8,
      children: [
        _QuickStatCard(title: 'Revenus totaux', value: '125 750 000 GNF', trend: '+15.8%', trendUp: true, icon: Icons.trending_up, color: Colors.green),
        _QuickStatCard(title: 'Transactions', value: '1 547', trend: '+8.2%', trendUp: true, icon: Icons.receipt_long, color: Colors.blue),
        _QuickStatCard(title: 'Nouveaux marchands', value: '23', trend: '+12', trendUp: true, icon: Icons.store, color: Colors.orange),
        _QuickStatCard(title: 'Taux de succes', value: '97.8%', trend: '+0.5%', trendUp: true, icon: Icons.check_circle, color: Colors.teal),
      ],
    );
  }

  Widget _buildRevenueChart() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.grey.shade200, blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Evolution des revenus', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              IconButton(icon: const Icon(Icons.download), onPressed: () => _exportChart('revenus')),
            ],
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 200,
            child: LineChart(
              LineChartData(
                gridData: FlGridData(show: true, drawVerticalLine: false),
                titlesData: FlTitlesData(
                  leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        final labels = _selectedPeriod == 'week'
                          ? ['L', 'M', 'M', 'J', 'V', 'S', 'D']
                          : ['S1', 'S2', 'S3', 'S4'];
                        final i = value.toInt();
                        return i >= 0 && i < labels.length ? Text(labels[i], style: const TextStyle(fontSize: 12)) : const Text('');
                      },
                    ),
                  ),
                ),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: const [FlSpot(0, 15), FlSpot(1, 22), FlSpot(2, 18), FlSpot(3, 28), FlSpot(4, 25), FlSpot(5, 30), FlSpot(6, 27)],
                    isCurved: true,
                    color: Colors.indigo,
                    barWidth: 3,
                    dotData: const FlDotData(show: true),
                    belowBarData: BarAreaData(show: true, color: Colors.indigo.withValues(alpha: 0.1)),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProviderChart() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.grey.shade200, blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Repartition par operateur', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 24),
          Row(
            children: [
              SizedBox(
                width: 150,
                height: 150,
                child: PieChart(
                  PieChartData(
                    sections: [
                      PieChartSectionData(value: 60, color: Colors.orange, title: '60%', titleStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      PieChartSectionData(value: 32, color: Colors.yellow.shade700, title: '32%', titleStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      PieChartSectionData(value: 8, color: Colors.blue, title: '8%', titleStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    ],
                    sectionsSpace: 2,
                    centerSpaceRadius: 30,
                  ),
                ),
              ),
              const SizedBox(width: 24),
              Expanded(
                child: Column(
                  children: [
                    _LegendItem(color: Colors.orange, label: 'Orange Money', value: '75 450 000 GNF'),
                    _LegendItem(color: Colors.yellow.shade700, label: 'MTN MoMo', value: '40 300 000 GNF'),
                    _LegendItem(color: Colors.blue, label: 'Wave', value: '10 000 000 GNF'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildExportSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.indigo.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.indigo.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.download, color: Colors.indigo),
              SizedBox(width: 12),
              Text('Exporter les donnees', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _ExportButton(label: 'Transactions (CSV)', icon: Icons.table_chart, onTap: () => _export('transactions', 'csv')),
              _ExportButton(label: 'Transactions (Excel)', icon: Icons.grid_on, onTap: () => _export('transactions', 'excel')),
              _ExportButton(label: 'Marchands (CSV)', icon: Icons.store, onTap: () => _export('merchants', 'csv')),
              _ExportButton(label: 'Rapport PDF', icon: Icons.picture_as_pdf, onTap: () => _export('report', 'pdf')),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildReportsList() {
    final reports = [
      _ReportItem(title: 'Rapport mensuel - Janvier 2024', date: '01/02/2024', type: 'pdf'),
      _ReportItem(title: 'Transactions Q4 2023', date: '15/01/2024', type: 'excel'),
      _ReportItem(title: 'Analyse marchands', date: '10/01/2024', type: 'pdf'),
      _ReportItem(title: 'Rapport annuel 2023', date: '05/01/2024', type: 'pdf'),
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.grey.shade200, blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Rapports generes', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          ...reports.map((report) => ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(
              backgroundColor: report.type == 'pdf' ? Colors.red.shade100 : Colors.green.shade100,
              child: Icon(
                report.type == 'pdf' ? Icons.picture_as_pdf : Icons.table_chart,
                color: report.type == 'pdf' ? Colors.red : Colors.green,
              ),
            ),
            title: Text(report.title),
            subtitle: Text(report.date),
            trailing: IconButton(
              icon: const Icon(Icons.download),
              onPressed: () {},
            ),
          )),
        ],
      ),
    );
  }

  void _exportChart(String type) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Export du graphique $type en cours...'), backgroundColor: Colors.blue),
    );
  }

  void _export(String type, String format) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Export $type en $format en cours...'), backgroundColor: Colors.green),
    );
  }
}

class _QuickStatCard extends StatelessWidget {
  final String title;
  final String value;
  final String trend;
  final bool trendUp;
  final IconData icon;
  final Color color;

  const _QuickStatCard({required this.title, required this.value, required this.trend, required this.trendUp, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.grey.shade200, blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, color: color, size: 20),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(color: (trendUp ? Colors.green : Colors.red).withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
                child: Row(
                  children: [
                    Icon(trendUp ? Icons.arrow_upward : Icons.arrow_downward, size: 12, color: trendUp ? Colors.green : Colors.red),
                    Text(trend, style: TextStyle(fontSize: 10, color: trendUp ? Colors.green : Colors.red)),
                  ],
                ),
              ),
            ],
          ),
          Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          Text(title, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
        ],
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;
  final String value;

  const _LegendItem({required this.color, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Container(width: 12, height: 12, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
                Text(value, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ExportButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const _ExportButton({required this.label, required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 18),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.indigo,
        side: const BorderSide(color: Colors.indigo),
      ),
    );
  }
}

class _ReportItem {
  final String title;
  final String date;
  final String type;

  _ReportItem({required this.title, required this.date, required this.type});
}
