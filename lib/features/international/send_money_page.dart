import 'package:flutter/material.dart';
import '../../data/models/country.dart';
import 'services/exchange_rate_service.dart';
import 'widgets/country_selector.dart';
import 'transfer_confirmation_page.dart';

/// Page pour envoyer de l'argent a l'international
class SendMoneyPage extends StatefulWidget {
  const SendMoneyPage({super.key});

  @override
  State<SendMoneyPage> createState() => _SendMoneyPageState();
}

class _SendMoneyPageState extends State<SendMoneyPage> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _recipientNameController = TextEditingController();
  final _recipientPhoneController = TextEditingController();

  Country _selectedCountry = Country.sendDestinations.first;
  TransferEstimate? _estimate;

  @override
  void dispose() {
    _amountController.dispose();
    _recipientNameController.dispose();
    _recipientPhoneController.dispose();
    super.dispose();
  }

  void _updateEstimate() {
    final amountText = _amountController.text.replaceAll(' ', '');
    final amount = double.tryParse(amountText);

    if (amount != null && amount > 0) {
      setState(() {
        _estimate = ExchangeRateService.estimate(
          amountToSend: amount,
          fromCountry: 'GN',
          fromCurrency: 'GNF',
          toCountry: _selectedCountry.code,
          toCurrency: _selectedCountry.currency,
        );
      });
    } else {
      setState(() {
        _estimate = null;
      });
    }
  }

  void _selectCountry() async {
    final country = await showModalBottomSheet<Country>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => CountrySelector(
        countries: Country.sendDestinations,
        selectedCountry: _selectedCountry,
        title: 'Envoyer vers',
      ),
    );

    if (country != null) {
      setState(() {
        _selectedCountry = country;
      });
      _updateEstimate();
    }
  }

  String _formatAmount(String value) {
    final number = value.replaceAll(' ', '');
    if (number.isEmpty) return '';

    final intValue = int.tryParse(number);
    if (intValue == null) return value;

    final buffer = StringBuffer();
    final str = intValue.toString();
    int count = 0;

    for (int i = str.length - 1; i >= 0; i--) {
      buffer.write(str[i]);
      count++;
      if (count == 3 && i > 0) {
        buffer.write(' ');
        count = 0;
      }
    }

    return buffer.toString().split('').reversed.join('');
  }

  void _proceed() {
    if (!_formKey.currentState!.validate() || _estimate == null) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => TransferConfirmationPage(
          isSending: true,
          recipientName: _recipientNameController.text.trim(),
          recipientPhone: _recipientPhoneController.text.trim(),
          recipientCountry: _selectedCountry,
          estimate: _estimate!,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Envoyer de l\'argent'),
        backgroundColor: Colors.blue.shade700,
        foregroundColor: Colors.white,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Pays destinataire
            Text(
              'Pays destinataire',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 8),
            InkWell(
              onTap: _selectCountry,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Text(
                      _selectedCountry.flag,
                      style: const TextStyle(fontSize: 32),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _selectedCountry.nameFr,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          Text(
                            'Devise: ${_selectedCountry.currency}',
                            style: TextStyle(color: Colors.grey.shade600),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.arrow_drop_down, color: Colors.grey.shade600),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Montant a envoyer
            Text(
              'Montant a envoyer (GNF)',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              decoration: InputDecoration(
                hintText: '0',
                suffixText: 'GNF',
                prefixIcon: const Icon(Icons.payments, size: 28),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Colors.grey.shade50,
              ),
              onChanged: (value) {
                final formatted = _formatAmount(value);
                if (formatted != value) {
                  _amountController.value = TextEditingValue(
                    text: formatted,
                    selection: TextSelection.collapsed(offset: formatted.length),
                  );
                }
                _updateEstimate();
              },
              validator: (value) {
                final amount = int.tryParse(value?.replaceAll(' ', '') ?? '');
                if (amount == null || amount < ExchangeRateService.minAmountGnf) {
                  return 'Minimum: ${ExchangeRateService.minAmountGnf} GNF';
                }
                if (amount > ExchangeRateService.maxAmountGnf) {
                  return 'Maximum: ${ExchangeRateService.maxAmountGnf} GNF';
                }
                return null;
              },
            ),
            const SizedBox(height: 8),
            Text(
              'Min: 10,000 GNF - Max: 50,000,000 GNF',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
            ),
            const SizedBox(height: 24),

            // Estimation
            if (_estimate != null) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.blue.shade200),
                ),
                child: Column(
                  children: [
                    _EstimateRow(
                      label: 'Montant envoye',
                      value: ExchangeRateService.formatAmount(
                        _estimate!.amountSent,
                        'GNF',
                      ),
                    ),
                    const Divider(height: 16),
                    _EstimateRow(
                      label: 'Frais de transfert',
                      value: ExchangeRateService.formatAmount(
                        _estimate!.fees,
                        'GNF',
                      ),
                    ),
                    const Divider(height: 16),
                    _EstimateRow(
                      label: 'Total a payer',
                      value: ExchangeRateService.formatAmount(
                        _estimate!.total,
                        'GNF',
                      ),
                      isBold: true,
                    ),
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.green.shade100,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        children: [
                          Text(
                            'Le destinataire recevra',
                            style: TextStyle(color: Colors.green.shade800),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            ExchangeRateService.formatAmount(
                              _estimate!.amountReceived,
                              _estimate!.currencyReceived,
                            ),
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: Colors.green.shade800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Taux: 1 ${_estimate!.currencyReceived} = ${ExchangeRateService.formatAmount(1 / _estimate!.exchangeRate, 'GNF')}',
                      style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],

            // Informations du destinataire
            Text(
              'Informations du destinataire',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _recipientNameController,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: 'Nom complet',
                hintText: 'Ex: Jean Dupont',
                prefixIcon: const Icon(Icons.person),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Colors.grey.shade50,
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Veuillez entrer le nom du destinataire';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _recipientPhoneController,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: 'Numero de telephone',
                hintText: 'Ex: 612345678',
                prefixIcon: const Icon(Icons.phone),
                prefixText: '${_selectedCountry.phonePrefix} ',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Colors.grey.shade50,
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Veuillez entrer le numero';
                }
                if (value.trim().length < 8) {
                  return 'Numero invalide';
                }
                return null;
              },
            ),
            const SizedBox(height: 32),

            // Bouton continuer
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _estimate != null ? _proceed : null,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: Colors.blue.shade700,
                  foregroundColor: Colors.white,
                ),
                child: const Text(
                  'Continuer',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EstimateRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isBold;

  const _EstimateRow({
    required this.label,
    required this.value,
    this.isBold = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label),
        Text(
          value,
          style: TextStyle(
            fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            fontSize: isBold ? 16 : 14,
          ),
        ),
      ],
    );
  }
}
