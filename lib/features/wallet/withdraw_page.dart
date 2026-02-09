import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/localization/app_localizations.dart';
import '../../data/models/wallet_transaction.dart';
import '../../data/models/two_factor_code.dart';
import '../auth/two_factor_verification_page.dart';
import 'providers/wallet_provider.dart';

/// Page de retrait du portefeuille
class WithdrawPage extends StatefulWidget {
  const WithdrawPage({super.key});

  @override
  State<WithdrawPage> createState() => _WithdrawPageState();
}

class _WithdrawPageState extends State<WithdrawPage> {
  final _amountController = TextEditingController();
  final _phoneController = TextEditingController();

  SourceType _selectedDestination = SourceType.orangeMoney;
  bool _isProcessing = false;
  int _fee = 0;

  @override
  void initState() {
    super.initState();
    _amountController.addListener(_updateFee);
  }

  @override
  void dispose() {
    _amountController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _updateFee() {
    final amount = int.tryParse(_amountController.text) ?? 0;
    if (amount > 0) {
      final provider = context.read<WalletProvider>();
      setState(() {
        _fee = provider.calculateWithdrawalFee(amount);
      });
    } else {
      setState(() => _fee = 0);
    }
  }

  String _formatAmount(int amount) {
    return amount.toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (match) => '${match.group(1)} ',
    );
  }

  Future<void> _processWithdrawal() async {
    final amount = int.tryParse(_amountController.text) ?? 0;
    if (amount <= 0) {
      _showError('Veuillez entrer un montant valide');
      return;
    }

    if (_phoneController.text.isEmpty) {
      _showError('Veuillez entrer le numero de telephone de destination');
      return;
    }

    final provider = context.read<WalletProvider>();
    final totalAmount = amount + _fee;

    if (!provider.hasSufficientBalance(totalAmount)) {
      _showError(AppLocalizations.of(context)!.translate('insufficient_balance'));
      return;
    }

    // Verifier si 2FA est requis pour ce montant
    final requires2FA = await provider.checkRequires2FA(amount);
    if (requires2FA) {
      final settings = await provider.get2FASettings();
      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => TwoFactorVerificationPage(
              userPhone: provider.userPhone,
              userEmail: settings.email,
              purpose: TwoFactorPurpose.transaction,
              transactionAmount: amount,
              onSuccess: () {
                Navigator.pop(context); // Fermer la page 2FA
                _executeWithdrawal(amount); // Executer le retrait
              },
            ),
          ),
        );
      }
      return;
    }

    _executeWithdrawal(amount);
  }

  Future<void> _executeWithdrawal(int amount) async {
    setState(() => _isProcessing = true);

    try {
      final provider = context.read<WalletProvider>();
      final transaction = await provider.initiateWithdrawal(
        amount: amount,
        destination: _selectedDestination,
        phoneNumber: _phoneController.text,
      );

      if (transaction != null) {
        _showSuccess(amount);
      } else if (provider.error != null) {
        _showError(provider.error!);
      }
    } finally {
      setState(() => _isProcessing = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  void _showSuccess(int amount) {
    final l10n = AppLocalizations.of(context)!;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.green, size: 32),
            const SizedBox(width: 12),
            Text(l10n.translate('withdraw_success')),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${_formatAmount(amount)} GNF envoyes vers:'),
            const SizedBox(height: 8),
            Text(
              _phoneController.text,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            const SizedBox(height: 8),
            Text(
              'Via ${_selectedDestination.displayName}',
              style: TextStyle(color: Colors.grey.shade600),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _withdrawAll() {
    final provider = context.read<WalletProvider>();
    // Calculer le montant maximum en tenant compte des frais
    // balance = amount + fee
    // balance = amount + (amount * 0.01)
    // balance = amount * 1.01
    // amount = balance / 1.01
    int maxAmount = (provider.balance / 1.01).floor();

    // Ajuster pour s'assurer que amount + fee <= balance
    int fee = provider.calculateWithdrawalFee(maxAmount);
    while (maxAmount + fee > provider.balance && maxAmount > 0) {
      maxAmount -= 100;
      fee = provider.calculateWithdrawalFee(maxAmount);
    }

    _amountController.text = maxAmount.toString();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.translate('withdraw')),
      ),
      body: Consumer<WalletProvider>(
        builder: (context, provider, child) {
          final amount = int.tryParse(_amountController.text) ?? 0;
          final totalAmount = amount + _fee;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Solde disponible
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.green.shade200),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Solde disponible',
                            style: TextStyle(color: Colors.grey.shade600),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            provider.formattedBalanceWithCurrency,
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: Colors.green.shade700,
                            ),
                          ),
                        ],
                      ),
                      TextButton(
                        onPressed: _withdrawAll,
                        child: const Text('Tout retirer'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Selection de la destination
                Text(
                  l10n.translate('withdraw_to'),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _DestinationButton(
                        name: 'Orange Money',
                        color: Colors.orange,
                        isSelected: _selectedDestination == SourceType.orangeMoney,
                        onTap: () => setState(() => _selectedDestination = SourceType.orangeMoney),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _DestinationButton(
                        name: 'MTN MoMo',
                        color: Colors.yellow.shade700,
                        isSelected: _selectedDestination == SourceType.mtnMomo,
                        onTap: () => setState(() => _selectedDestination = SourceType.mtnMomo),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Numero de telephone
                Text(
                  'Numero de telephone',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    hintText: '6XX XXX XXX',
                    prefixText: '+224 ',
                    prefixIcon: const Icon(Icons.phone),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 24),

                // Montant
                Text(
                  l10n.amount,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _amountController,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  decoration: InputDecoration(
                    hintText: '0',
                    suffixText: 'GNF',
                    prefixIcon: const Icon(Icons.attach_money),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    errorText: totalAmount > provider.balance
                        ? l10n.translate('insufficient_balance')
                        : null,
                  ),
                ),
                const SizedBox(height: 24),

                // Resume
                if (amount > 0)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Montant', style: TextStyle(color: Colors.grey.shade600)),
                            Text('${_formatAmount(amount)} GNF'),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Frais (1%)', style: TextStyle(color: Colors.grey.shade600)),
                            Text('${_formatAmount(_fee)} GNF'),
                          ],
                        ),
                        const Divider(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Total', style: TextStyle(fontWeight: FontWeight.bold)),
                            Text(
                              '${_formatAmount(totalAmount)} GNF',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: totalAmount > provider.balance ? Colors.red : Colors.black,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 32),

                // Bouton de confirmation
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: (_isProcessing || totalAmount > provider.balance)
                        ? null
                        : _processWithdrawal,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: _isProcessing
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                          )
                        : Text(
                            l10n.translate('withdraw'),
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _DestinationButton extends StatelessWidget {
  final String name;
  final Color color;
  final bool isSelected;
  final VoidCallback onTap;

  const _DestinationButton({
    required this.name,
    required this.color,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? color.withValues(alpha: 0.15) : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? color : Colors.grey.shade300,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.phone_android, color: Colors.white),
            ),
            const SizedBox(height: 8),
            Text(
              name,
              style: TextStyle(
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: isSelected ? color : Colors.black87,
              ),
            ),
            if (isSelected) ...[
              const SizedBox(height: 4),
              Icon(Icons.check_circle, color: color, size: 20),
            ],
          ],
        ),
      ),
    );
  }
}
