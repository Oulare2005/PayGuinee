import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/localization/app_localizations.dart';
import '../../data/models/contact.dart';
import '../../data/models/two_factor_code.dart';
import '../contacts/contacts_page.dart';
import '../auth/two_factor_verification_page.dart';
import 'providers/wallet_provider.dart';

/// Page de transfert vers un autre utilisateur
class TransferPage extends StatefulWidget {
  const TransferPage({super.key});

  @override
  State<TransferPage> createState() => _TransferPageState();
}

class _TransferPageState extends State<TransferPage> {
  final _amountController = TextEditingController();
  final _phoneController = TextEditingController();
  final _descriptionController = TextEditingController();

  bool _isProcessing = false;

  final List<int> _quickAmounts = [5000, 10000, 25000, 50000, 100000];

  @override
  void dispose() {
    _amountController.dispose();
    _phoneController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  String _formatAmount(int amount) {
    return amount.toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (match) => '${match.group(1)} ',
    );
  }

  void _selectQuickAmount(int amount) {
    _amountController.text = amount.toString();
    setState(() {});
  }

  Future<void> _selectContact() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ContactsPage(
          selectMode: true,
          onContactSelected: (contact) {
            _phoneController.text = contact.phone;
            setState(() {});
          },
        ),
      ),
    );
  }

  Future<void> _processTransfer() async {
    final amount = int.tryParse(_amountController.text) ?? 0;
    if (amount <= 0) {
      _showError('Veuillez entrer un montant valide');
      return;
    }

    if (_phoneController.text.isEmpty) {
      _showError('Veuillez entrer le numero du destinataire');
      return;
    }

    final provider = context.read<WalletProvider>();

    if (!provider.hasSufficientBalance(amount)) {
      _showError(AppLocalizations.of(context)!.translate('insufficient_balance'));
      return;
    }

    // Afficher la confirmation
    final confirmed = await _showConfirmation(amount);
    if (!confirmed) return;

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
                _executeTransfer(amount); // Executer le transfert
              },
            ),
          ),
        );
      }
      return;
    }

    _executeTransfer(amount);
  }

  Future<void> _executeTransfer(int amount) async {
    setState(() => _isProcessing = true);

    try {
      final provider = context.read<WalletProvider>();
      final success = await provider.transferToUser(
        amount: amount,
        recipientPhone: _phoneController.text,
        description: _descriptionController.text.isNotEmpty
            ? _descriptionController.text
            : null,
      );

      if (success) {
        _showSuccess(amount);
      } else if (provider.error != null) {
        _showError(provider.error!);
      }
    } finally {
      setState(() => _isProcessing = false);
    }
  }

  Future<bool> _showConfirmation(int amount) async {
    return await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmer le transfert'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Vous allez envoyer:'),
            const SizedBox(height: 8),
            Text(
              '${_formatAmount(amount)} GNF',
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text('Vers: ${_phoneController.text}'),
            if (_descriptionController.text.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Message: ${_descriptionController.text}',
                style: TextStyle(color: Colors.grey.shade600),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
            child: const Text('Confirmer'),
          ),
        ],
      ),
    ) ?? false;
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
            Text(l10n.translate('transfer_success')),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.send, color: Colors.blue, size: 48),
            const SizedBox(height: 16),
            Text(
              '${_formatAmount(amount)} GNF',
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Envoyes a ${_phoneController.text}',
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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.translate('transfer')),
      ),
      body: Consumer<WalletProvider>(
        builder: (context, provider, child) {
          final amount = int.tryParse(_amountController.text) ?? 0;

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
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.blue.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.account_balance_wallet, color: Colors.blue.shade700),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Solde disponible',
                            style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                          ),
                          Text(
                            provider.formattedBalanceWithCurrency,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.blue.shade700,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Destinataire
                Text(
                  l10n.translate('transfer_to'),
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
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.contacts),
                      onPressed: _selectContact,
                      tooltip: 'Choisir un contact',
                    ),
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
                    errorText: amount > provider.balance
                        ? l10n.translate('insufficient_balance')
                        : null,
                  ),
                ),
                const SizedBox(height: 16),

                // Montants rapides
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _quickAmounts.map((amt) {
                    final isSelected = _amountController.text == amt.toString();
                    return ActionChip(
                      label: Text('${_formatAmount(amt)}'),
                      backgroundColor: isSelected ? Colors.blue : null,
                      labelStyle: TextStyle(
                        color: isSelected ? Colors.white : null,
                      ),
                      onPressed: () => _selectQuickAmount(amt),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 24),

                // Description (optionnel)
                Text(
                  'Message (optionnel)',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _descriptionController,
                  maxLines: 2,
                  decoration: InputDecoration(
                    hintText: 'Ex: Remboursement, Cadeau...',
                    prefixIcon: const Icon(Icons.message),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 32),

                // Bouton de confirmation
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: (_isProcessing || amount <= 0 || amount > provider.balance)
                        ? null
                        : _processTransfer,
                    icon: _isProcessing
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                          )
                        : const Icon(Icons.send),
                    label: Text(
                      l10n.translate('transfer'),
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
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
