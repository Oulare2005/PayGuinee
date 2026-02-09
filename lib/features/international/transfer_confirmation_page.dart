import 'package:flutter/material.dart';
import '../../data/models/country.dart';
import 'services/exchange_rate_service.dart';
import '../payment/ussd_launcher.dart';

/// Page de confirmation du transfert international
class TransferConfirmationPage extends StatefulWidget {
  final bool isSending; // true = envoyer, false = recevoir
  final String recipientName;
  final String recipientPhone;
  final Country recipientCountry;
  final TransferEstimate estimate;

  const TransferConfirmationPage({
    super.key,
    required this.isSending,
    required this.recipientName,
    required this.recipientPhone,
    required this.recipientCountry,
    required this.estimate,
  });

  @override
  State<TransferConfirmationPage> createState() => _TransferConfirmationPageState();
}

class _TransferConfirmationPageState extends State<TransferConfirmationPage> {
  bool _isProcessing = false;
  String? _selectedProvider;

  final List<Map<String, dynamic>> _providers = [
    {
      'id': 'orange_money',
      'name': 'Orange Money',
      'color': Colors.orange,
      'icon': 'OM',
      'ussdCode': '*144*5*',
    },
    {
      'id': 'wave',
      'name': 'Wave',
      'color': Colors.blue,
      'icon': 'W',
      'ussdCode': '*932*',
    },
    {
      'id': 'mtn_momo',
      'name': 'MTN MoMo',
      'color': Colors.yellow.shade700,
      'icon': 'MTN',
      'ussdCode': '*156*2*',
    },
  ];

  Future<void> _confirmTransfer() async {
    if (_selectedProvider == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Veuillez selectionner un mode de paiement'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isProcessing = true);

    try {
      // Trouver le provider selectionne
      final provider = _providers.firstWhere((p) => p['id'] == _selectedProvider);
      final ussdBase = provider['ussdCode'] as String;

      // Generer le code USSD pour le transfert international
      // Format generique: *code*montant*numero#
      final amount = widget.estimate.total.toInt();
      final phone = widget.recipientPhone.replaceAll(' ', '');
      final ussdCode = '$ussdBase$amount*$phone#';

      // Lancer le code USSD
      final result = await UssdLauncher.launchUssd(ussdCode);

      if (mounted) {
        if (result.success) {
          _showSuccessDialog(ussdCode);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(result.error ?? 'Erreur lors du lancement'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  void _showSuccessDialog(String ussdCode) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: Colors.green.shade100,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.check_circle,
                color: Colors.green.shade600,
                size: 50,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Transfert initie!',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Suivez les instructions sur l\'ecran USSD pour completer le transfert.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade600),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  Text(
                    'Destinataire',
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.recipientName,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    '${widget.recipientCountry.flag} ${widget.recipientCountry.nameFr}',
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Montant',
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    ExchangeRateService.formatAmount(
                      widget.estimate.amountReceived,
                      widget.estimate.currencyReceived,
                    ),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 20,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop(); // Fermer dialog
                Navigator.of(context).pop(); // Retour page precedente
                Navigator.of(context).pop(); // Retour accueil
              },
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                backgroundColor: Colors.green,
              ),
              child: const Text('Termine'),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Confirmer le transfert'),
        backgroundColor: Colors.blue.shade700,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // Resume du transfert
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.blue.shade700, Colors.blue.shade500],
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                const Text(
                  'Envoyer',
                  style: TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 8),
                Text(
                  ExchangeRateService.formatAmount(
                    widget.estimate.amountSent,
                    widget.estimate.currencySent,
                  ),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                const Icon(Icons.arrow_downward, color: Colors.white70),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      widget.recipientCountry.flag,
                      style: const TextStyle(fontSize: 24),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      ExchangeRateService.formatAmount(
                        widget.estimate.amountReceived,
                        widget.estimate.currencyReceived,
                      ),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Destinataire
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Destinataire',
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: Colors.blue.shade100,
                      child: Icon(Icons.person, color: Colors.blue.shade700),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.recipientName,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          Text(
                            '${widget.recipientCountry.phonePrefix} ${widget.recipientPhone}',
                            style: TextStyle(color: Colors.grey.shade600),
                          ),
                          Text(
                            '${widget.recipientCountry.flag} ${widget.recipientCountry.nameFr}',
                            style: TextStyle(color: Colors.grey.shade600),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Details
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                _DetailRow(
                  label: 'Montant envoye',
                  value: ExchangeRateService.formatAmount(
                    widget.estimate.amountSent,
                    widget.estimate.currencySent,
                  ),
                ),
                const Divider(height: 20),
                _DetailRow(
                  label: 'Frais',
                  value: ExchangeRateService.formatAmount(
                    widget.estimate.fees,
                    widget.estimate.currencySent,
                  ),
                ),
                const Divider(height: 20),
                _DetailRow(
                  label: 'Total a payer',
                  value: ExchangeRateService.formatAmount(
                    widget.estimate.total,
                    widget.estimate.currencySent,
                  ),
                  isBold: true,
                ),
                const Divider(height: 20),
                _DetailRow(
                  label: 'Taux de change',
                  value: '1 ${widget.estimate.currencyReceived} = ${ExchangeRateService.formatAmount(1 / widget.estimate.exchangeRate, 'GNF')}',
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Selection du provider
          Text(
            'Payer avec',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 12),
          Row(
            children: _providers.map((provider) {
              final isSelected = _selectedProvider == provider['id'];
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: InkWell(
                    onTap: () {
                      setState(() {
                        _selectedProvider = provider['id'] as String;
                      });
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? (provider['color'] as Color).withValues(alpha:0.15)
                            : Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected
                              ? provider['color'] as Color
                              : Colors.grey.shade300,
                          width: isSelected ? 2 : 1,
                        ),
                      ),
                      child: Column(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: provider['color'] as Color,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Center(
                              child: Text(
                                provider['icon'] as String,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            provider['name'] as String,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight:
                                  isSelected ? FontWeight.bold : FontWeight.normal,
                              color: isSelected
                                  ? provider['color'] as Color
                                  : Colors.black87,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 32),

          // Bouton confirmer
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isProcessing ? null : _confirmTransfer,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
              ),
              child: _isProcessing
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      'Confirmer le transfert',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isBold;

  const _DetailRow({
    required this.label,
    required this.value,
    this.isBold = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(color: Colors.grey.shade700),
        ),
        Text(
          value,
          style: TextStyle(
            fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ],
    );
  }
}
