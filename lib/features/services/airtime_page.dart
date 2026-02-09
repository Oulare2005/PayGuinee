import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import 'dart:convert';
import '../wallet/providers/wallet_provider.dart';

/// Page d'achat de credit telephone
class AirtimePage extends StatefulWidget {
  const AirtimePage({super.key});

  @override
  State<AirtimePage> createState() => _AirtimePageState();
}

class _AirtimePageState extends State<AirtimePage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _phoneController = TextEditingController();
  final _amountController = TextEditingController();

  String _selectedOperator = 'orange';
  String _selectedType = 'credit'; // credit, data, forfait
  bool _isLoading = false;
  bool _useWallet = false;
  List<Map<String, dynamic>> _recentNumbers = [];

  final List<int> _quickAmounts = [1000, 2000, 5000, 10000, 20000, 50000];

  final Map<String, Map<String, dynamic>> _operators = {
    'orange': {
      'name': 'Orange',
      'color': Colors.orange,
      'prefixes': ['620', '621', '622', '623', '624', '625', '626', '627', '628', '629'],
      'dataPackages': [
        {'name': '100 MB', 'price': 5000, 'validity': '1 jour'},
        {'name': '500 MB', 'price': 10000, 'validity': '7 jours'},
        {'name': '1 GB', 'price': 20000, 'validity': '30 jours'},
        {'name': '3 GB', 'price': 50000, 'validity': '30 jours'},
        {'name': '5 GB', 'price': 75000, 'validity': '30 jours'},
        {'name': '10 GB', 'price': 100000, 'validity': '30 jours'},
      ],
    },
    'mtn': {
      'name': 'MTN',
      'color': Colors.yellow.shade700,
      'prefixes': ['660', '661', '662', '663', '664', '665', '666', '667', '668', '669'],
      'dataPackages': [
        {'name': '100 MB', 'price': 4500, 'validity': '1 jour'},
        {'name': '500 MB', 'price': 9000, 'validity': '7 jours'},
        {'name': '1 GB', 'price': 18000, 'validity': '30 jours'},
        {'name': '3 GB', 'price': 45000, 'validity': '30 jours'},
        {'name': '5 GB', 'price': 70000, 'validity': '30 jours'},
        {'name': '10 GB', 'price': 95000, 'validity': '30 jours'},
      ],
    },
  };

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadRecentNumbers();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _phoneController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _loadRecentNumbers() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString('recent_airtime_numbers');
    if (data != null) {
      _recentNumbers = (json.decode(data) as List).cast<Map<String, dynamic>>();
      setState(() {});
    }
  }

  Future<void> _saveRecentNumber(String phone, String operator) async {
    _recentNumbers.removeWhere((n) => n['phone'] == phone);
    _recentNumbers.insert(0, {'phone': phone, 'operator': operator});
    if (_recentNumbers.length > 5) _recentNumbers = _recentNumbers.take(5).toList();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('recent_airtime_numbers', json.encode(_recentNumbers));
  }

  void _detectOperator(String phone) {
    if (phone.length >= 3) {
      final prefix = phone.substring(0, 3);
      for (final entry in _operators.entries) {
        if ((entry.value['prefixes'] as List).contains(prefix)) {
          setState(() => _selectedOperator = entry.key);
          return;
        }
      }
    }
  }

  void _selectQuickAmount(int amount) {
    _amountController.text = amount.toString();
    setState(() {});
  }

  Future<void> _processRecharge() async {
    if (_phoneController.text.isEmpty) {
      _showError('Veuillez entrer un numero de telephone');
      return;
    }
    if (_selectedType == 'credit' && _amountController.text.isEmpty) {
      _showError('Veuillez entrer un montant');
      return;
    }

    final amount = int.tryParse(_amountController.text) ?? 0;

    // Paiement par portefeuille
    if (_useWallet && amount > 0) {
      final walletProvider = context.read<WalletProvider>();

      if (!walletProvider.hasSufficientBalance(amount)) {
        _showError('Solde insuffisant dans le portefeuille');
        return;
      }

      setState(() => _isLoading = true);

      try {
        final success = await walletProvider.purchaseAirtime(
          amount: amount,
          phoneNumber: _phoneController.text,
          operator: _operators[_selectedOperator]!['name'] as String,
        );

        if (success) {
          await _saveRecentNumber(_phoneController.text, _selectedOperator);
          _showSuccess();
        } else {
          _showError(walletProvider.error ?? 'Erreur lors de l\'achat');
        }
      } finally {
        setState(() => _isLoading = false);
      }
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Simuler l'appel API
      await Future.delayed(const Duration(seconds: 2));

      await _saveRecentNumber(_phoneController.text, _selectedOperator);

      _showSuccess();
    } catch (e) {
      _showError('Erreur: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  void _showSuccess() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.check_circle, color: Colors.green, size: 32),
            SizedBox(width: 12),
            Text('Succes'),
          ],
        ),
        content: Text(
          _selectedType == 'credit'
              ? 'Recharge de ${_amountController.text} GNF effectuee pour ${_phoneController.text}'
              : 'Forfait active pour ${_phoneController.text}',
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _phoneController.clear();
              _amountController.clear();
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final operator = _operators[_selectedOperator]!;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Recharge Telephone'),
        bottom: TabBar(
          controller: _tabController,
          onTap: (index) => setState(() => _selectedType = index == 0 ? 'credit' : 'data'),
          tabs: const [
            Tab(text: 'Credit'),
            Tab(text: 'Forfait Data'),
          ],
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Selection operateur
            Text('Operateur', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            Row(
              children: _operators.entries.map((entry) {
                final isSelected = _selectedOperator == entry.key;
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(right: entry.key == 'orange' ? 8 : 0),
                    child: InkWell(
                      onTap: () => setState(() => _selectedOperator = entry.key),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? (entry.value['color'] as Color).withValues(alpha: 0.2)
                              : Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected ? entry.value['color'] as Color : Colors.grey.shade300,
                            width: isSelected ? 2 : 1,
                          ),
                        ),
                        child: Column(
                          children: [
                            Icon(
                              Icons.sim_card,
                              color: entry.value['color'] as Color,
                              size: 32,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              entry.value['name'] as String,
                              style: TextStyle(
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 24),

            // Numero de telephone
            Text('Numero de telephone', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            TextField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                hintText: '6XX XXX XXX',
                prefixIcon: const Icon(Icons.phone),
                prefixText: '+224 ',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onChanged: _detectOperator,
            ),

            // Numeros recents
            if (_recentNumbers.isNotEmpty) ...[
              const SizedBox(height: 12),
              SizedBox(
                height: 40,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: _recentNumbers.length,
                  itemBuilder: (context, index) {
                    final number = _recentNumbers[index];
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ActionChip(
                        avatar: Icon(
                          Icons.history,
                          size: 16,
                          color: _operators[number['operator']]?['color'] as Color? ?? Colors.grey,
                        ),
                        label: Text(number['phone']),
                        onPressed: () {
                          _phoneController.text = number['phone'];
                          _selectedOperator = number['operator'];
                          setState(() {});
                        },
                      ),
                    );
                  },
                ),
              ),
            ],
            const SizedBox(height: 24),

            // Contenu selon le type
            if (_selectedType == 'credit') ...[
              // Montant
              Text('Montant', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              TextField(
                controller: _amountController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  hintText: '0',
                  suffixText: 'GNF',
                  prefixIcon: const Icon(Icons.attach_money),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 16),

              // Montants rapides
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _quickAmounts.map((amount) {
                  return ActionChip(
                    label: Text('$amount GNF'),
                    backgroundColor: _amountController.text == amount.toString()
                        ? operator['color'] as Color
                        : null,
                    labelStyle: TextStyle(
                      color: _amountController.text == amount.toString() ? Colors.white : null,
                    ),
                    onPressed: () => _selectQuickAmount(amount),
                  );
                }).toList(),
              ),
            ] else ...[
              // Forfaits data
              Text('Forfaits disponibles', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              ...(operator['dataPackages'] as List).map((pkg) {
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: (operator['color'] as Color).withValues(alpha: 0.2),
                      child: Icon(Icons.wifi, color: operator['color'] as Color),
                    ),
                    title: Text(pkg['name'], style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('Validite: ${pkg['validity']}'),
                    trailing: Text(
                      '${pkg['price']} GNF',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: operator['color'] as Color,
                      ),
                    ),
                    onTap: () {
                      _amountController.text = pkg['price'].toString();
                      _processRecharge();
                    },
                  ),
                );
              }),
            ],

            const SizedBox(height: 24),

            // Option paiement par portefeuille
            if (_selectedType == 'credit') ...[
              Consumer<WalletProvider>(
                builder: (context, walletProvider, child) {
                  return InkWell(
                    onTap: () => setState(() => _useWallet = !_useWallet),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: _useWallet ? Colors.green.shade50 : Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _useWallet ? Colors.green : Colors.grey.shade300,
                          width: _useWallet ? 2 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.account_balance_wallet,
                            color: _useWallet ? Colors.green : Colors.grey,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Payer avec le portefeuille',
                                  style: TextStyle(fontWeight: FontWeight.w600),
                                ),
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
                          if (_useWallet)
                            const Icon(Icons.check_circle, color: Colors.green),
                        ],
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 24),
            ],

            // Bouton de validation
            if (_selectedType == 'credit')
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _processRecharge,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _useWallet ? Colors.green : operator['color'] as Color,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : const Text('Recharger', style: TextStyle(fontSize: 18)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
