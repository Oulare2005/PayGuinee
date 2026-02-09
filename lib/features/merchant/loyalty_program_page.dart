import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

/// Page de gestion du programme de fidelite
class LoyaltyProgramPage extends StatefulWidget {
  const LoyaltyProgramPage({super.key});

  @override
  State<LoyaltyProgramPage> createState() => _LoyaltyProgramPageState();
}

class _LoyaltyProgramPageState extends State<LoyaltyProgramPage> {
  bool _programEnabled = false;
  int _pointsPerGNF = 1; // 1 point pour X GNF
  int _gnfPerPoint = 1000; // 1000 GNF = 1 point
  List<LoyaltyReward> _rewards = [];
  List<LoyaltyCustomer> _topCustomers = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    _programEnabled = prefs.getBool('loyalty_enabled') ?? false;
    _gnfPerPoint = prefs.getInt('loyalty_gnf_per_point') ?? 1000;

    final rewardsData = prefs.getString('loyalty_rewards');
    if (rewardsData != null) {
      final list = json.decode(rewardsData) as List;
      _rewards = list.map((e) => LoyaltyReward.fromMap(e)).toList();
    } else {
      // Recompenses par defaut
      _rewards = [
        LoyaltyReward(id: '1', name: 'Reduction 5%', pointsCost: 100, type: 'discount', value: 5),
        LoyaltyReward(id: '2', name: 'Reduction 10%', pointsCost: 200, type: 'discount', value: 10),
        LoyaltyReward(id: '3', name: 'Cadeau surprise', pointsCost: 500, type: 'gift', value: 0),
      ];
    }

    // Clients fideles (simulation)
    _topCustomers = [
      LoyaltyCustomer(phone: '620123456', name: 'Mamadou Diallo', points: 450, totalSpent: 4500000),
      LoyaltyCustomer(phone: '621234567', name: 'Fatoumata Bah', points: 320, totalSpent: 3200000),
      LoyaltyCustomer(phone: '622345678', name: 'Alpha Barry', points: 280, totalSpent: 2800000),
      LoyaltyCustomer(phone: '623456789', name: 'Mariama Camara', points: 150, totalSpent: 1500000),
      LoyaltyCustomer(phone: '624567890', name: 'Ibrahima Sow', points: 100, totalSpent: 1000000),
    ];

    setState(() => _isLoading = false);
  }

  Future<void> _saveSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('loyalty_enabled', _programEnabled);
    await prefs.setInt('loyalty_gnf_per_point', _gnfPerPoint);
    await prefs.setString('loyalty_rewards', json.encode(_rewards.map((e) => e.toMap()).toList()));
  }

  void _showAddRewardDialog() {
    final nameController = TextEditingController();
    final pointsController = TextEditingController();
    final valueController = TextEditingController();
    String selectedType = 'discount';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Nouvelle recompense'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Nom de la recompense',
                    hintText: 'Ex: Reduction 15%',
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: pointsController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Points necessaires',
                    hintText: 'Ex: 150',
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: selectedType,
                  decoration: const InputDecoration(labelText: 'Type'),
                  items: const [
                    DropdownMenuItem(value: 'discount', child: Text('Reduction (%)')),
                    DropdownMenuItem(value: 'cashback', child: Text('Cashback (GNF)')),
                    DropdownMenuItem(value: 'gift', child: Text('Cadeau')),
                  ],
                  onChanged: (value) => setDialogState(() => selectedType = value!),
                ),
                if (selectedType != 'gift') ...[
                  const SizedBox(height: 16),
                  TextField(
                    controller: valueController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: selectedType == 'discount' ? 'Pourcentage' : 'Montant (GNF)',
                      hintText: selectedType == 'discount' ? 'Ex: 15' : 'Ex: 5000',
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Annuler'),
            ),
            ElevatedButton(
              onPressed: () {
                if (nameController.text.isNotEmpty && pointsController.text.isNotEmpty) {
                  final reward = LoyaltyReward(
                    id: DateTime.now().millisecondsSinceEpoch.toString(),
                    name: nameController.text,
                    pointsCost: int.parse(pointsController.text),
                    type: selectedType,
                    value: selectedType == 'gift' ? 0 : int.parse(valueController.text),
                  );
                  setState(() => _rewards.add(reward));
                  _saveSettings();
                  Navigator.pop(context);
                }
              },
              child: const Text('Ajouter'),
            ),
          ],
        ),
      ),
    );
  }

  void _deleteReward(LoyaltyReward reward) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer la recompense'),
        content: Text('Supprimer "${reward.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () {
              setState(() => _rewards.removeWhere((r) => r.id == reward.id));
              _saveSettings();
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Programme Fidelite'),
        backgroundColor: Colors.purple,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Activation
                  Card(
                    child: SwitchListTile(
                      secondary: const Icon(Icons.card_giftcard, color: Colors.purple),
                      title: const Text('Activer le programme'),
                      subtitle: Text(_programEnabled ? 'Actif' : 'Desactive'),
                      value: _programEnabled,
                      onChanged: (value) {
                        setState(() => _programEnabled = value);
                        _saveSettings();
                      },
                    ),
                  ),
                  const SizedBox(height: 16),

                  if (_programEnabled) ...[
                    // Configuration des points
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Configuration des points',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                const Text('1 point pour chaque '),
                                const SizedBox(width: 8),
                                SizedBox(
                                  width: 100,
                                  child: DropdownButtonFormField<int>(
                                    value: _gnfPerPoint,
                                    decoration: const InputDecoration(
                                      isDense: true,
                                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                    ),
                                    items: const [
                                      DropdownMenuItem(value: 500, child: Text('500')),
                                      DropdownMenuItem(value: 1000, child: Text('1 000')),
                                      DropdownMenuItem(value: 2000, child: Text('2 000')),
                                      DropdownMenuItem(value: 5000, child: Text('5 000')),
                                    ],
                                    onChanged: (value) {
                                      setState(() => _gnfPerPoint = value!);
                                      _saveSettings();
                                    },
                                  ),
                                ),
                                const Text(' GNF'),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Exemple: Un achat de ${_formatAmount(50000)} GNF = ${50000 ~/ _gnfPerPoint} points',
                              style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Recompenses
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Recompenses',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                        ),
                        TextButton.icon(
                          onPressed: _showAddRewardDialog,
                          icon: const Icon(Icons.add),
                          label: const Text('Ajouter'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ..._rewards.map((reward) => _RewardCard(
                      reward: reward,
                      onDelete: () => _deleteReward(reward),
                    )),
                    const SizedBox(height: 24),

                    // Top clients
                    const Text(
                      'Meilleurs clients',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                    ),
                    const SizedBox(height: 12),
                    Card(
                      child: ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _topCustomers.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final customer = _topCustomers[index];
                          return ListTile(
                            leading: CircleAvatar(
                              backgroundColor: Colors.purple.shade50,
                              child: Text(
                                '${index + 1}',
                                style: TextStyle(
                                  color: Colors.purple.shade700,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            title: Text(customer.name),
                            subtitle: Text('+224 ${customer.phone}'),
                            trailing: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  '${customer.points} pts',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.purple,
                                  ),
                                ),
                                Text(
                                  '${_formatAmount(customer.totalSpent)} GNF',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Statistiques
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Statistiques',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                            const SizedBox(height: 16),
                            _StatRow(
                              label: 'Total clients fideles',
                              value: '${_topCustomers.length}',
                              icon: Icons.people,
                            ),
                            _StatRow(
                              label: 'Points distribues',
                              value: '${_topCustomers.fold(0, (sum, c) => sum + c.points)}',
                              icon: Icons.stars,
                            ),
                            _StatRow(
                              label: 'Points echanges',
                              value: '0',
                              icon: Icons.redeem,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ] else ...[
                    // Programme desactive
                    Center(
                      child: Column(
                        children: [
                          const SizedBox(height: 60),
                          Icon(Icons.card_giftcard, size: 80, color: Colors.grey.shade400),
                          const SizedBox(height: 24),
                          Text(
                            'Programme de fidelite desactive',
                            style: TextStyle(
                              fontSize: 18,
                              color: Colors.grey.shade600,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Activez le programme pour recompenser vos clients fideles et augmenter vos ventes',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey.shade500),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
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

class _RewardCard extends StatelessWidget {
  final LoyaltyReward reward;
  final VoidCallback onDelete;

  const _RewardCard({required this.reward, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: _getTypeColor().withValues(alpha: 0.2),
          child: Icon(_getTypeIcon(), color: _getTypeColor()),
        ),
        title: Text(reward.name),
        subtitle: Text(_getSubtitle()),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.purple.shade50,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${reward.pointsCost} pts',
                style: TextStyle(
                  color: Colors.purple.shade700,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.delete, color: Colors.red, size: 20),
              onPressed: onDelete,
            ),
          ],
        ),
      ),
    );
  }

  Color _getTypeColor() {
    switch (reward.type) {
      case 'discount':
        return Colors.green;
      case 'cashback':
        return Colors.blue;
      case 'gift':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  IconData _getTypeIcon() {
    switch (reward.type) {
      case 'discount':
        return Icons.percent;
      case 'cashback':
        return Icons.payments;
      case 'gift':
        return Icons.card_giftcard;
      default:
        return Icons.star;
    }
  }

  String _getSubtitle() {
    switch (reward.type) {
      case 'discount':
        return 'Reduction de ${reward.value}%';
      case 'cashback':
        return 'Cashback de ${reward.value} GNF';
      case 'gift':
        return 'Cadeau special';
      default:
        return '';
    }
  }
}

class _StatRow extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _StatRow({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: Colors.purple, size: 20),
          const SizedBox(width: 12),
          Expanded(child: Text(label)),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}

class LoyaltyReward {
  final String id;
  final String name;
  final int pointsCost;
  final String type; // discount, cashback, gift
  final int value;

  LoyaltyReward({
    required this.id,
    required this.name,
    required this.pointsCost,
    required this.type,
    required this.value,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'pointsCost': pointsCost,
    'type': type,
    'value': value,
  };

  factory LoyaltyReward.fromMap(Map<String, dynamic> map) => LoyaltyReward(
    id: map['id'],
    name: map['name'],
    pointsCost: map['pointsCost'],
    type: map['type'],
    value: map['value'],
  );
}

class LoyaltyCustomer {
  final String phone;
  final String name;
  final int points;
  final int totalSpent;

  LoyaltyCustomer({
    required this.phone,
    required this.name,
    required this.points,
    required this.totalSpent,
  });
}
