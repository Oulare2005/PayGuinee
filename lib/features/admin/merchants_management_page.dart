import 'package:flutter/material.dart';

/// Page de gestion des marchands
class MerchantsManagementPage extends StatefulWidget {
  const MerchantsManagementPage({super.key});

  @override
  State<MerchantsManagementPage> createState() => _MerchantsManagementPageState();
}

class _MerchantsManagementPageState extends State<MerchantsManagementPage> {
  final _searchController = TextEditingController();
  String _filter = 'all'; // all, active, pending, suspended
  List<MerchantData> _merchants = [];
  List<MerchantData> _filteredMerchants = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadMerchants();
  }

  Future<void> _loadMerchants() async {
    setState(() => _isLoading = true);
    try {
      await Future.delayed(const Duration(milliseconds: 500));
      _merchants = [
        MerchantData(id: '1', name: 'Boutique Alpha', phone: '620123456', code: 'MRC001', status: 'active', revenue: 15000000, transactions: 234, createdAt: DateTime.now().subtract(const Duration(days: 30))),
        MerchantData(id: '2', name: 'Epicerie Centrale', phone: '621234567', code: 'MRC002', status: 'active', revenue: 8500000, transactions: 156, createdAt: DateTime.now().subtract(const Duration(days: 25))),
        MerchantData(id: '3', name: 'Pharmacie Sante+', phone: '622345678', code: 'MRC003', status: 'pending', revenue: 0, transactions: 0, createdAt: DateTime.now().subtract(const Duration(days: 2))),
        MerchantData(id: '4', name: 'Restaurant Le Delice', phone: '623456789', code: 'MRC004', status: 'active', revenue: 22000000, transactions: 445, createdAt: DateTime.now().subtract(const Duration(days: 60))),
        MerchantData(id: '5', name: 'Cyber Cafe Net', phone: '624567890', code: 'MRC005', status: 'suspended', revenue: 3200000, transactions: 89, createdAt: DateTime.now().subtract(const Duration(days: 45))),
        MerchantData(id: '6', name: 'Supermarche Bon Prix', phone: '625678901', code: 'MRC006', status: 'active', revenue: 45000000, transactions: 678, createdAt: DateTime.now().subtract(const Duration(days: 90))),
      ];
      _applyFilters();
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _applyFilters() {
    _filteredMerchants = _merchants.where((m) {
      final matchesSearch = _searchController.text.isEmpty ||
          m.name.toLowerCase().contains(_searchController.text.toLowerCase()) ||
          m.phone.contains(_searchController.text) ||
          m.code.toLowerCase().contains(_searchController.text.toLowerCase());

      final matchesFilter = _filter == 'all' || m.status == _filter;

      return matchesSearch && matchesFilter;
    }).toList();
    setState(() {});
  }

  void _showMerchantDetails(MerchantData merchant) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Header
            Row(
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: _getStatusColor(merchant.status).withValues(alpha: 0.2),
                  child: Text(
                    merchant.name.substring(0, 1),
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: _getStatusColor(merchant.status),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(merchant.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                      Text('Code: ${merchant.code}', style: TextStyle(color: Colors.grey.shade600)),
                    ],
                  ),
                ),
                _StatusBadge(status: merchant.status),
              ],
            ),
            const SizedBox(height: 24),

            // Stats
            Row(
              children: [
                Expanded(child: _DetailStat(label: 'Revenus', value: '${_formatAmount(merchant.revenue)} GNF')),
                Expanded(child: _DetailStat(label: 'Transactions', value: merchant.transactions.toString())),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: _DetailStat(label: 'Telephone', value: '+224 ${merchant.phone}')),
                Expanded(child: _DetailStat(label: 'Inscrit le', value: _formatDate(merchant.createdAt))),
              ],
            ),
            const SizedBox(height: 24),

            // Actions
            const Text('Actions', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (merchant.status == 'pending')
                  ElevatedButton.icon(
                    onPressed: () => _updateStatus(merchant, 'active'),
                    icon: const Icon(Icons.check),
                    label: const Text('Valider'),
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                  ),
                if (merchant.status == 'active')
                  OutlinedButton.icon(
                    onPressed: () => _updateStatus(merchant, 'suspended'),
                    icon: const Icon(Icons.pause),
                    label: const Text('Suspendre'),
                  ),
                if (merchant.status == 'suspended')
                  ElevatedButton.icon(
                    onPressed: () => _updateStatus(merchant, 'active'),
                    icon: const Icon(Icons.play_arrow),
                    label: const Text('Reactiver'),
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
                  ),
                OutlinedButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.history),
                  label: const Text('Historique'),
                ),
                OutlinedButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.message),
                  label: const Text('Contacter'),
                ),
              ],
            ),
            const Spacer(),
            if (merchant.status != 'active')
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => _deleteMerchant(merchant),
                  icon: const Icon(Icons.delete, color: Colors.red),
                  label: const Text('Supprimer', style: TextStyle(color: Colors.red)),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _updateStatus(MerchantData merchant, String newStatus) {
    Navigator.pop(context);
    setState(() {
      final index = _merchants.indexWhere((m) => m.id == merchant.id);
      if (index != -1) {
        _merchants[index] = merchant.copyWith(status: newStatus);
        _applyFilters();
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Statut mis a jour: $newStatus'), backgroundColor: Colors.green),
    );
  }

  void _deleteMerchant(MerchantData merchant) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer le marchand'),
        content: Text('Supprimer "${merchant.name}" ?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
              setState(() {
                _merchants.removeWhere((m) => m.id == merchant.id);
                _applyFilters();
              });
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
  }

  void _showAddMerchantDialog() {
    final nameController = TextEditingController();
    final phoneController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Nouveau marchand'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: 'Nom du commerce', prefixIcon: Icon(Icons.store)),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: phoneController,
              decoration: const InputDecoration(labelText: 'Telephone', prefixIcon: Icon(Icons.phone), prefixText: '+224 '),
              keyboardType: TextInputType.phone,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
          ElevatedButton(
            onPressed: () {
              if (nameController.text.isNotEmpty && phoneController.text.isNotEmpty) {
                final newMerchant = MerchantData(
                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                  name: nameController.text,
                  phone: phoneController.text,
                  code: 'MRC${_merchants.length + 1}'.padLeft(6, '0'),
                  status: 'pending',
                  revenue: 0,
                  transactions: 0,
                  createdAt: DateTime.now(),
                );
                setState(() {
                  _merchants.add(newMerchant);
                  _applyFilters();
                });
                Navigator.pop(context);
              }
            },
            child: const Text('Ajouter'),
          ),
        ],
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'active': return Colors.green;
      case 'pending': return Colors.orange;
      case 'suspended': return Colors.red;
      default: return Colors.grey;
    }
  }

  String _formatAmount(int amount) {
    return amount.toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (match) => '${match.group(1)} ',
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Search and filter
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Rechercher un marchand...',
                  prefixIcon: const Icon(Icons.search),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  filled: true,
                ),
                onChanged: (_) => _applyFilters(),
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _FilterChip(label: 'Tous', isSelected: _filter == 'all', onTap: () => setState(() { _filter = 'all'; _applyFilters(); })),
                    _FilterChip(label: 'Actifs', isSelected: _filter == 'active', color: Colors.green, onTap: () => setState(() { _filter = 'active'; _applyFilters(); })),
                    _FilterChip(label: 'En attente', isSelected: _filter == 'pending', color: Colors.orange, onTap: () => setState(() { _filter = 'pending'; _applyFilters(); })),
                    _FilterChip(label: 'Suspendus', isSelected: _filter == 'suspended', color: Colors.red, onTap: () => setState(() { _filter = 'suspended'; _applyFilters(); })),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Stats bar
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          color: Colors.grey.shade100,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              Text('Total: ${_merchants.length}'),
              Text('Actifs: ${_merchants.where((m) => m.status == 'active').length}', style: const TextStyle(color: Colors.green)),
              Text('En attente: ${_merchants.where((m) => m.status == 'pending').length}', style: const TextStyle(color: Colors.orange)),
            ],
          ),
        ),

        // List
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _filteredMerchants.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.store_mall_directory, size: 64, color: Colors.grey.shade400),
                          const SizedBox(height: 16),
                          Text('Aucun marchand trouve', style: TextStyle(color: Colors.grey.shade600)),
                        ],
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: _loadMerchants,
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _filteredMerchants.length,
                        itemBuilder: (context, index) {
                          final merchant = _filteredMerchants[index];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: _getStatusColor(merchant.status).withValues(alpha: 0.2),
                                child: Text(
                                  merchant.name.substring(0, 1),
                                  style: TextStyle(fontWeight: FontWeight.bold, color: _getStatusColor(merchant.status)),
                                ),
                              ),
                              title: Text(merchant.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                              subtitle: Text('${merchant.code} • +224 ${merchant.phone}'),
                              trailing: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  _StatusBadge(status: merchant.status),
                                  const SizedBox(height: 4),
                                  Text('${merchant.transactions} tx', style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                                ],
                              ),
                              onTap: () => _showMerchantDetails(merchant),
                            ),
                          );
                        },
                      ),
                    ),
        ),
      ],
    );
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
        label: Text(label),
        selected: isSelected,
        selectedColor: (color ?? Colors.indigo).withValues(alpha: 0.2),
        checkmarkColor: color ?? Colors.indigo,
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
    final colors = {'active': Colors.green, 'pending': Colors.orange, 'suspended': Colors.red};
    final labels = {'active': 'Actif', 'pending': 'En attente', 'suspended': 'Suspendu'};

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: (colors[status] ?? Colors.grey).withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        labels[status] ?? status,
        style: TextStyle(fontSize: 11, color: colors[status] ?? Colors.grey, fontWeight: FontWeight.w500),
      ),
    );
  }
}

class _DetailStat extends StatelessWidget {
  final String label;
  final String value;

  const _DetailStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

class MerchantData {
  final String id;
  final String name;
  final String phone;
  final String code;
  final String status;
  final int revenue;
  final int transactions;
  final DateTime createdAt;

  MerchantData({
    required this.id,
    required this.name,
    required this.phone,
    required this.code,
    required this.status,
    required this.revenue,
    required this.transactions,
    required this.createdAt,
  });

  MerchantData copyWith({String? status}) => MerchantData(
    id: id,
    name: name,
    phone: phone,
    code: code,
    status: status ?? this.status,
    revenue: revenue,
    transactions: transactions,
    createdAt: createdAt,
  );
}
