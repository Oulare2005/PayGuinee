import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import 'dart:convert';
import '../wallet/providers/wallet_provider.dart';

/// Page d'epargne
class SavingsPage extends StatefulWidget {
  const SavingsPage({super.key});

  @override
  State<SavingsPage> createState() => _SavingsPageState();
}

class _SavingsPageState extends State<SavingsPage> {
  List<SavingsGoal> _goals = [];
  int _totalSavings = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final data = prefs.getString('savings_goals');
      if (data != null) {
        final list = json.decode(data) as List;
        _goals = list.map((e) => SavingsGoal.fromMap(e)).toList();
      }
      _totalSavings = _goals.fold(0, (sum, g) => sum + g.currentAmount);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _saveData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('savings_goals', json.encode(_goals.map((e) => e.toMap()).toList()));
  }

  void _showCreateGoalDialog() {
    final nameController = TextEditingController();
    final targetController = TextEditingController();
    final icons = [
      Icons.home, Icons.directions_car, Icons.school, Icons.flight,
      Icons.phone_android, Icons.celebration, Icons.medical_services, Icons.shopping_bag,
    ];
    IconData selectedIcon = Icons.savings;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Nouvel objectif d\'epargne'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Nom de l\'objectif',
                    hintText: 'Ex: Voyage, Telephone, Mariage...',
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: targetController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Montant cible',
                    suffixText: 'GNF',
                  ),
                ),
                const SizedBox(height: 16),
                const Text('Choisir une icone:'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: icons.map((icon) {
                    final isSelected = selectedIcon == icon;
                    return InkWell(
                      onTap: () => setDialogState(() => selectedIcon = icon),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: isSelected ? Colors.green.shade100 : Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isSelected ? Colors.green : Colors.transparent,
                          ),
                        ),
                        child: Icon(icon, color: isSelected ? Colors.green : Colors.grey),
                      ),
                    );
                  }).toList(),
                ),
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
                if (nameController.text.isNotEmpty && targetController.text.isNotEmpty) {
                  final goal = SavingsGoal(
                    id: DateTime.now().millisecondsSinceEpoch.toString(),
                    name: nameController.text,
                    targetAmount: int.parse(targetController.text),
                    currentAmount: 0,
                    icon: selectedIcon.codePoint,
                    createdAt: DateTime.now(),
                  );
                  setState(() => _goals.add(goal));
                  _saveData();
                  Navigator.pop(context);
                }
              },
              child: const Text('Creer'),
            ),
          ],
        ),
      ),
    );
  }

  void _showDepositDialog(SavingsGoal goal) {
    final amountController = TextEditingController();
    bool useWallet = false;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          final walletProvider = context.watch<WalletProvider>();

          return AlertDialog(
            title: Text('Deposer sur "${goal.name}"'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Solde actuel: ${_formatAmount(goal.currentAmount)} GNF',
                  style: TextStyle(color: Colors.grey.shade600),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: amountController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Montant a deposer',
                    suffixText: 'GNF',
                  ),
                ),
                const SizedBox(height: 16),
                // Option portefeuille
                InkWell(
                  onTap: () => setDialogState(() => useWallet = !useWallet),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: useWallet ? Colors.green.shade50 : Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: useWallet ? Colors.green : Colors.grey.shade300,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.account_balance_wallet,
                          color: useWallet ? Colors.green : Colors.grey,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Depuis le portefeuille'),
                              Text(
                                'Solde: ${walletProvider.formattedBalanceWithCurrency}',
                                style: TextStyle(
                                  color: Colors.grey.shade600,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (useWallet)
                          const Icon(Icons.check_circle, color: Colors.green),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Annuler'),
              ),
              ElevatedButton(
                onPressed: () async {
                  final amount = int.tryParse(amountController.text) ?? 0;
                  if (amount > 0) {
                    if (useWallet) {
                      // Payer depuis le portefeuille
                      if (!walletProvider.hasSufficientBalance(amount)) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Solde insuffisant'),
                            backgroundColor: Colors.red,
                          ),
                        );
                        return;
                      }

                      final success = await walletProvider.fundSavings(
                        amount: amount,
                        savingsGoalId: goal.id,
                        savingsGoalName: goal.name,
                      );

                      if (!success) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(walletProvider.error ?? 'Erreur'),
                            backgroundColor: Colors.red,
                          ),
                        );
                        return;
                      }
                    }

                    final index = _goals.indexWhere((g) => g.id == goal.id);
                    if (index != -1) {
                      _goals[index] = goal.copyWith(
                        currentAmount: goal.currentAmount + amount,
                      );
                      _totalSavings += amount;
                      _saveData();
                      setState(() {});
                    }
                    Navigator.pop(context);
                    _showSuccessSnackbar('$amount GNF deposes avec succes');
                  }
                },
                child: const Text('Deposer'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showWithdrawDialog(SavingsGoal goal) {
    final amountController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Retirer de "${goal.name}"'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Solde disponible: ${_formatAmount(goal.currentAmount)} GNF',
              style: TextStyle(color: Colors.grey.shade600),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: amountController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Montant a retirer',
                suffixText: 'GNF',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () {
              final amount = int.tryParse(amountController.text) ?? 0;
              if (amount > 0 && amount <= goal.currentAmount) {
                final index = _goals.indexWhere((g) => g.id == goal.id);
                if (index != -1) {
                  _goals[index] = goal.copyWith(
                    currentAmount: goal.currentAmount - amount,
                  );
                  _totalSavings -= amount;
                  _saveData();
                  setState(() {});
                }
                Navigator.pop(context);
                _showSuccessSnackbar('$amount GNF retires avec succes');
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
            child: const Text('Retirer'),
          ),
        ],
      ),
    );
  }

  void _deleteGoal(SavingsGoal goal) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer l\'objectif'),
        content: Text('Supprimer "${goal.name}" et son solde de ${_formatAmount(goal.currentAmount)} GNF?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _totalSavings -= goal.currentAmount;
                _goals.removeWhere((g) => g.id == goal.id);
              });
              _saveData();
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
  }

  void _showSuccessSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.green),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mon Epargne'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Total epargne
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.green.shade600, Colors.green.shade400],
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      children: [
                        const Text(
                          'Total epargne',
                          style: TextStyle(color: Colors.white70, fontSize: 16),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${_formatAmount(_totalSavings)} GNF',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${_goals.length} objectif${_goals.length > 1 ? 's' : ''}',
                          style: const TextStyle(color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Liste des objectifs
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Mes objectifs',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: _showCreateGoalDialog,
                        icon: const Icon(Icons.add),
                        label: const Text('Ajouter'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  if (_goals.isEmpty)
                    Center(
                      child: Column(
                        children: [
                          const SizedBox(height: 40),
                          Icon(Icons.savings, size: 64, color: Colors.grey.shade400),
                          const SizedBox(height: 16),
                          Text(
                            'Aucun objectif d\'epargne',
                            style: TextStyle(color: Colors.grey.shade600),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            onPressed: _showCreateGoalDialog,
                            icon: const Icon(Icons.add),
                            label: const Text('Creer un objectif'),
                          ),
                        ],
                      ),
                    )
                  else
                    ..._goals.map((goal) => _SavingsGoalCard(
                      goal: goal,
                      onDeposit: () => _showDepositDialog(goal),
                      onWithdraw: () => _showWithdrawDialog(goal),
                      onDelete: () => _deleteGoal(goal),
                    )),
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

class _SavingsGoalCard extends StatelessWidget {
  final SavingsGoal goal;
  final VoidCallback onDeposit;
  final VoidCallback onWithdraw;
  final VoidCallback onDelete;

  const _SavingsGoalCard({
    required this.goal,
    required this.onDeposit,
    required this.onWithdraw,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final progress = goal.targetAmount > 0 ? goal.currentAmount / goal.targetAmount : 0.0;
    final progressPercent = (progress * 100).clamp(0, 100).toStringAsFixed(0);

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: Colors.green.shade50,
                  child: Icon(
                    IconData(goal.icon, fontFamily: 'MaterialIcons'),
                    color: Colors.green,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        goal.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        '${_formatAmount(goal.currentAmount)} / ${_formatAmount(goal.targetAmount)} GNF',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                PopupMenuButton(
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(Icons.delete, color: Colors.red, size: 20),
                          SizedBox(width: 8),
                          Text('Supprimer'),
                        ],
                      ),
                    ),
                  ],
                  onSelected: (value) {
                    if (value == 'delete') onDelete();
                  },
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Barre de progression
            Stack(
              children: [
                Container(
                  height: 8,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade200,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                FractionallySizedBox(
                  widthFactor: progress.clamp(0, 1),
                  child: Container(
                    height: 8,
                    decoration: BoxDecoration(
                      color: progress >= 1 ? Colors.green : Colors.blue,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '$progressPercent% atteint',
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 16),

            // Boutons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onDeposit,
                    icon: const Icon(Icons.add),
                    label: const Text('Deposer'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: goal.currentAmount > 0 ? onWithdraw : null,
                    icon: const Icon(Icons.remove),
                    label: const Text('Retirer'),
                  ),
                ),
              ],
            ),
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

class SavingsGoal {
  final String id;
  final String name;
  final int targetAmount;
  final int currentAmount;
  final int icon;
  final DateTime createdAt;

  SavingsGoal({
    required this.id,
    required this.name,
    required this.targetAmount,
    required this.currentAmount,
    required this.icon,
    required this.createdAt,
  });

  SavingsGoal copyWith({int? currentAmount}) => SavingsGoal(
    id: id,
    name: name,
    targetAmount: targetAmount,
    currentAmount: currentAmount ?? this.currentAmount,
    icon: icon,
    createdAt: createdAt,
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'targetAmount': targetAmount,
    'currentAmount': currentAmount,
    'icon': icon,
    'createdAt': createdAt.toIso8601String(),
  };

  factory SavingsGoal.fromMap(Map<String, dynamic> map) => SavingsGoal(
    id: map['id'],
    name: map['name'],
    targetAmount: map['targetAmount'],
    currentAmount: map['currentAmount'],
    icon: map['icon'],
    createdAt: DateTime.parse(map['createdAt']),
  );
}
