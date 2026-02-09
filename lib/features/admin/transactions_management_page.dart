import 'package:flutter/material.dart';

/// Page de gestion des transactions
class TransactionsManagementPage extends StatefulWidget {
  const TransactionsManagementPage({super.key});

  @override
  State<TransactionsManagementPage> createState() => _TransactionsManagementPageState();
}

class _TransactionsManagementPageState extends State<TransactionsManagementPage> {
  String _filter = 'all';
  String _providerFilter = 'all';
  List<TransactionData> _transactions = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTransactions();
  }

  Future<void> _loadTransactions() async {
    setState(() => _isLoading = true);
    try {
      await Future.delayed(const Duration(milliseconds: 500));
      _transactions = [
        TransactionData(id: 'TX001', merchantName: 'Boutique Alpha', amount: 250000, provider: 'Orange Money', status: 'completed', phone: '620123456', createdAt: DateTime.now().subtract(const Duration(minutes: 5))),
        TransactionData(id: 'TX002', merchantName: 'Restaurant Le Delice', amount: 85000, provider: 'MTN MoMo', status: 'completed', phone: '660234567', createdAt: DateTime.now().subtract(const Duration(minutes: 15))),
        TransactionData(id: 'TX003', merchantName: 'Epicerie Centrale', amount: 15000, provider: 'Orange Money', status: 'pending', phone: '621345678', createdAt: DateTime.now().subtract(const Duration(minutes: 25))),
        TransactionData(id: 'TX004', merchantName: 'Cyber Cafe Net', amount: 5000, provider: 'Wave', status: 'completed', phone: '625456789', createdAt: DateTime.now().subtract(const Duration(hours: 1))),
        TransactionData(id: 'TX005', merchantName: 'Pharmacie Sante+', amount: 120000, provider: 'MTN MoMo', status: 'failed', phone: '661567890', errorMessage: 'Solde insuffisant', createdAt: DateTime.now().subtract(const Duration(hours: 2))),
        TransactionData(id: 'TX006', merchantName: 'Supermarche Bon Prix', amount: 450000, provider: 'Orange Money', status: 'completed', phone: '622678901', createdAt: DateTime.now().subtract(const Duration(hours: 3))),
        TransactionData(id: 'TX007', merchantName: 'Boutique Alpha', amount: 75000, provider: 'Orange Money', status: 'pending', phone: '623789012', createdAt: DateTime.now().subtract(const Duration(hours: 4))),
        TransactionData(id: 'TX008', merchantName: 'Restaurant Le Delice', amount: 32000, provider: 'MTN MoMo', status: 'cancelled', phone: '662890123', createdAt: DateTime.now().subtract(const Duration(hours: 5))),
      ];
    } finally {
      setState(() => _isLoading = false);
    }
  }

  List<TransactionData> get _filteredTransactions {
    return _transactions.where((t) {
      final matchesStatus = _filter == 'all' || t.status == _filter;
      final matchesProvider = _providerFilter == 'all' || t.provider == _providerFilter;
      return matchesStatus && matchesProvider;
    }).toList();
  }

  void _showTransactionDetails(TransactionData tx) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
            ),
            const SizedBox(height: 24),

            // Status icon
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: _getStatusColor(tx.status).withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(_getStatusIcon(tx.status), color: _getStatusColor(tx.status), size: 30),
            ),
            const SizedBox(height: 16),

            // Amount
            Text(
              '${_formatAmount(tx.amount)} GNF',
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            _StatusBadge(status: tx.status),
            const SizedBox(height: 24),

            // Details
            _DetailRow(label: 'ID Transaction', value: tx.id),
            _DetailRow(label: 'Marchand', value: tx.merchantName),
            _DetailRow(label: 'Telephone', value: '+224 ${tx.phone}'),
            _DetailRow(label: 'Operateur', value: tx.provider),
            _DetailRow(label: 'Date', value: _formatDateTime(tx.createdAt)),
            if (tx.errorMessage != null)
              _DetailRow(label: 'Erreur', value: tx.errorMessage!, isError: true),

            const SizedBox(height: 24),

            // Actions
            if (tx.status == 'pending')
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _updateStatus(tx, 'cancelled'),
                      icon: const Icon(Icons.close, color: Colors.red),
                      label: const Text('Annuler', style: TextStyle(color: Colors.red)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _updateStatus(tx, 'completed'),
                      icon: const Icon(Icons.check),
                      label: const Text('Valider'),
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                    ),
                  ),
                ],
              ),
            if (tx.status == 'failed')
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => _retryTransaction(tx),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Reessayer'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _updateStatus(TransactionData tx, String newStatus) {
    Navigator.pop(context);
    setState(() {
      final index = _transactions.indexWhere((t) => t.id == tx.id);
      if (index != -1) {
        _transactions[index] = tx.copyWith(status: newStatus);
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Transaction $newStatus'), backgroundColor: Colors.green),
    );
  }

  void _retryTransaction(TransactionData tx) {
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Nouvelle tentative en cours...'), backgroundColor: Colors.blue),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'completed': return Colors.green;
      case 'pending': return Colors.orange;
      case 'failed': return Colors.red;
      case 'cancelled': return Colors.grey;
      default: return Colors.grey;
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status) {
      case 'completed': return Icons.check_circle;
      case 'pending': return Icons.schedule;
      case 'failed': return Icons.error;
      case 'cancelled': return Icons.cancel;
      default: return Icons.help;
    }
  }

  Color _getProviderColor(String provider) {
    switch (provider) {
      case 'Orange Money': return Colors.orange;
      case 'MTN MoMo': return Colors.yellow.shade700;
      case 'Wave': return Colors.blue;
      default: return Colors.grey;
    }
  }

  String _formatAmount(int amount) {
    return amount.toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (match) => '${match.group(1)} ',
    );
  }

  String _formatDateTime(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final stats = {
      'total': _transactions.length,
      'completed': _transactions.where((t) => t.status == 'completed').length,
      'pending': _transactions.where((t) => t.status == 'pending').length,
      'failed': _transactions.where((t) => t.status == 'failed').length,
    };

    return Column(
      children: [
        // Filters
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // Status filter
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _FilterChip(label: 'Tous (${stats['total']})', isSelected: _filter == 'all', onTap: () => setState(() => _filter = 'all')),
                    _FilterChip(label: 'Completes', isSelected: _filter == 'completed', color: Colors.green, onTap: () => setState(() => _filter = 'completed')),
                    _FilterChip(label: 'En attente', isSelected: _filter == 'pending', color: Colors.orange, onTap: () => setState(() => _filter = 'pending')),
                    _FilterChip(label: 'Echouees', isSelected: _filter == 'failed', color: Colors.red, onTap: () => setState(() => _filter = 'failed')),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              // Provider filter
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _FilterChip(label: 'Tous operateurs', isSelected: _providerFilter == 'all', onTap: () => setState(() => _providerFilter = 'all')),
                    _FilterChip(label: 'Orange Money', isSelected: _providerFilter == 'Orange Money', color: Colors.orange, onTap: () => setState(() => _providerFilter = 'Orange Money')),
                    _FilterChip(label: 'MTN MoMo', isSelected: _providerFilter == 'MTN MoMo', color: Colors.yellow.shade700, onTap: () => setState(() => _providerFilter = 'MTN MoMo')),
                    _FilterChip(label: 'Wave', isSelected: _providerFilter == 'Wave', color: Colors.blue, onTap: () => setState(() => _providerFilter = 'Wave')),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Stats summary
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [Colors.indigo, Colors.indigo.shade300]),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _QuickStat(label: 'Aujourd\'hui', value: '${_formatAmount(_transactions.fold(0, (sum, t) => sum + t.amount))} GNF', color: Colors.white),
              Container(width: 1, height: 40, color: Colors.white30),
              _QuickStat(label: 'Transactions', value: _transactions.length.toString(), color: Colors.white),
              Container(width: 1, height: 40, color: Colors.white30),
              _QuickStat(label: 'En attente', value: stats['pending'].toString(), color: Colors.white),
            ],
          ),
        ),

        // List
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: _loadTransactions,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _filteredTransactions.length,
                    itemBuilder: (context, index) {
                      final tx = _filteredTransactions[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: ListTile(
                          leading: Container(
                            width: 45,
                            height: 45,
                            decoration: BoxDecoration(
                              color: _getStatusColor(tx.status).withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(_getStatusIcon(tx.status), color: _getStatusColor(tx.status)),
                          ),
                          title: Text(tx.merchantName, style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: _getProviderColor(tx.provider).withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(tx.provider, style: TextStyle(fontSize: 10, color: _getProviderColor(tx.provider))),
                              ),
                              const SizedBox(width: 8),
                              Text(tx.id, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                            ],
                          ),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text('${_formatAmount(tx.amount)} GNF', style: const TextStyle(fontWeight: FontWeight.bold)),
                              Text(_formatTime(tx.createdAt), style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
                            ],
                          ),
                          onTap: () => _showTransactionDetails(tx),
                        ),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }

  String _formatTime(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);
    if (diff.inMinutes < 60) return 'Il y a ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'Il y a ${diff.inHours}h';
    return '${date.day}/${date.month}';
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final Color? color;
  final VoidCallback onTap;

  const _FilterChip({required this.label, required this.isSelected, this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label, style: TextStyle(fontSize: 12)),
        selected: isSelected,
        selectedColor: (color ?? Colors.indigo).withValues(alpha: 0.2),
        onSelected: (_) => onTap(),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String status;

  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final colors = {'completed': Colors.green, 'pending': Colors.orange, 'failed': Colors.red, 'cancelled': Colors.grey};
    final labels = {'completed': 'Complete', 'pending': 'En attente', 'failed': 'Echoue', 'cancelled': 'Annule'};

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: (colors[status] ?? Colors.grey).withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(labels[status] ?? status, style: TextStyle(color: colors[status] ?? Colors.grey, fontWeight: FontWeight.w500)),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isError;

  const _DetailRow({required this.label, required this.value, this.isError = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: Colors.grey.shade600)),
          Text(value, style: TextStyle(fontWeight: FontWeight.w500, color: isError ? Colors.red : null)),
        ],
      ),
    );
  }
}

class _QuickStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _QuickStat({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: TextStyle(color: color, fontSize: 18, fontWeight: FontWeight.bold)),
        Text(label, style: TextStyle(color: color.withValues(alpha: 0.8), fontSize: 12)),
      ],
    );
  }
}

class TransactionData {
  final String id;
  final String merchantName;
  final int amount;
  final String provider;
  final String status;
  final String phone;
  final String? errorMessage;
  final DateTime createdAt;

  TransactionData({
    required this.id,
    required this.merchantName,
    required this.amount,
    required this.provider,
    required this.status,
    required this.phone,
    this.errorMessage,
    required this.createdAt,
  });

  TransactionData copyWith({String? status}) => TransactionData(
    id: id,
    merchantName: merchantName,
    amount: amount,
    provider: provider,
    status: status ?? this.status,
    phone: phone,
    errorMessage: errorMessage,
    createdAt: createdAt,
  );
}
