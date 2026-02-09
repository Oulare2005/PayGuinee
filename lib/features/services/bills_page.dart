import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../wallet/providers/wallet_provider.dart';

/// Page de paiement des factures
class BillsPage extends StatefulWidget {
  const BillsPage({super.key});

  @override
  State<BillsPage> createState() => _BillsPageState();
}

class _BillsPageState extends State<BillsPage> {
  final List<BillProvider> _providers = [
    BillProvider(
      id: 'edg',
      name: 'EDG - Electricite',
      icon: Icons.electric_bolt,
      color: Colors.amber,
      description: 'Electricite de Guinee',
      fields: ['Numero compteur', 'Numero client'],
    ),
    BillProvider(
      id: 'seg',
      name: 'SEG - Eau',
      icon: Icons.water_drop,
      color: Colors.blue,
      description: 'Societe des Eaux de Guinee',
      fields: ['Numero abonne'],
    ),
    BillProvider(
      id: 'canal',
      name: 'Canal+',
      icon: Icons.tv,
      color: Colors.black,
      description: 'Television par satellite',
      fields: ['Numero decodeur'],
    ),
    BillProvider(
      id: 'startimes',
      name: 'StarTimes',
      icon: Icons.live_tv,
      color: Colors.orange,
      description: 'Television numerique',
      fields: ['Numero smart card'],
    ),
    BillProvider(
      id: 'dstv',
      name: 'DStv',
      icon: Icons.connected_tv,
      color: Colors.blue.shade800,
      description: 'Television premium',
      fields: ['Numero smart card'],
    ),
    BillProvider(
      id: 'assurance',
      name: 'Assurance',
      icon: Icons.security,
      color: Colors.green,
      description: 'Primes d\'assurance',
      fields: ['Numero police'],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Paiement Factures'),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _providers.length,
        itemBuilder: (context, index) {
          final provider = _providers[index];
          return _BillProviderCard(
            provider: provider,
            onTap: () => _showPaymentDialog(provider),
          );
        },
      ),
    );
  }

  void _showPaymentDialog(BillProvider provider) {
    final controllers = provider.fields.map((f) => TextEditingController()).toList();
    final amountController = TextEditingController();
    bool isLoading = false;
    bool useWallet = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) {
          final walletProvider = context.watch<WalletProvider>();

          return Container(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
            ),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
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

                  // Provider info
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 24,
                        backgroundColor: provider.color.withValues(alpha: 0.2),
                        child: Icon(provider.icon, color: provider.color),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              provider.name,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              provider.description,
                              style: TextStyle(color: Colors.grey.shade600),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Champs
                  ...provider.fields.asMap().entries.map((entry) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: TextField(
                        controller: controllers[entry.key],
                        decoration: InputDecoration(
                          labelText: entry.value,
                          prefixIcon: const Icon(Icons.numbers),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    );
                  }),

                  // Montant
                  TextField(
                    controller: amountController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Montant',
                      prefixIcon: const Icon(Icons.attach_money),
                      suffixText: 'GNF',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Option portefeuille
                  InkWell(
                    onTap: () => setSheetState(() => useWallet = !useWallet),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: useWallet ? Colors.green.shade50 : Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: useWallet ? Colors.green : Colors.grey.shade300,
                          width: useWallet ? 2 : 1,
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
                          if (useWallet)
                            const Icon(Icons.check_circle, color: Colors.green),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Bouton payer
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: isLoading
                          ? null
                          : () async {
                              final amount = int.tryParse(amountController.text) ?? 0;

                              if (useWallet && amount > 0) {
                                if (!walletProvider.hasSufficientBalance(amount)) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Solde insuffisant'),
                                      backgroundColor: Colors.red,
                                    ),
                                  );
                                  return;
                                }

                                setSheetState(() => isLoading = true);

                                final success = await walletProvider.payBill(
                                  amount: amount,
                                  billProvider: provider.name,
                                  billReference: controllers.isNotEmpty
                                      ? controllers.first.text
                                      : '',
                                );

                                setSheetState(() => isLoading = false);

                                if (success) {
                                  Navigator.pop(context);
                                  _showSuccessDialog(provider.name, amountController.text);
                                } else {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(walletProvider.error ?? 'Erreur'),
                                      backgroundColor: Colors.red,
                                    ),
                                  );
                                }
                                return;
                              }

                              setSheetState(() => isLoading = true);

                              // Simuler le paiement
                              await Future.delayed(const Duration(seconds: 2));

                              setSheetState(() => isLoading = false);
                              Navigator.pop(context);

                              _showSuccessDialog(provider.name, amountController.text);
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: useWallet ? Colors.green : provider.color,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: isLoading
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                            )
                          : const Text('Payer', style: TextStyle(fontSize: 18)),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _showSuccessDialog(String provider, String amount) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.check_circle, color: Colors.green, size: 32),
            SizedBox(width: 12),
            Text('Paiement reussi'),
          ],
        ),
        content: Text('Votre paiement de $amount GNF pour $provider a ete effectue avec succes.'),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}

class _BillProviderCard extends StatelessWidget {
  final BillProvider provider;
  final VoidCallback onTap;

  const _BillProviderCard({
    required this.provider,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: provider.color.withValues(alpha: 0.2),
                child: Icon(provider.icon, color: provider.color, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      provider.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      provider.description,
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_ios, color: Colors.grey.shade400, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class BillProvider {
  final String id;
  final String name;
  final IconData icon;
  final Color color;
  final String description;
  final List<String> fields;

  BillProvider({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
    required this.description,
    required this.fields,
  });
}
