import 'package:flutter/material.dart';
import '../../data/models/country.dart';
import 'services/exchange_rate_service.dart';
import 'widgets/country_selector.dart';
import 'transfer_confirmation_page.dart';

/// Page pour envoyer de l'argent depuis l'international vers la Guinee
class SendToGuineaPage extends StatefulWidget {
  const SendToGuineaPage({super.key});

  @override
  State<SendToGuineaPage> createState() => _SendToGuineaPageState();
}

class _SendToGuineaPageState extends State<SendToGuineaPage> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _recipientNameController = TextEditingController();
  final _recipientPhoneController = TextEditingController();

  Country _selectedCountry = Country.receiveOrigins.first;
  TransferEstimate? _estimate;

  // Pays de destination (Guinee)
  Country get _guinea => Country.getByCode('GN')!;

  @override
  void dispose() {
    _amountController.dispose();
    _recipientNameController.dispose();
    _recipientPhoneController.dispose();
    super.dispose();
  }

  void _updateEstimate() {
    final amountText = _amountController.text.replaceAll(',', '.').replaceAll(' ', '');
    final amount = double.tryParse(amountText);

    if (amount != null && amount > 0) {
      setState(() {
        _estimate = ExchangeRateService.estimate(
          amountToSend: amount,
          fromCountry: _selectedCountry.code,
          fromCurrency: _selectedCountry.currency,
          toCountry: 'GN',
          toCurrency: 'GNF',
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
        countries: Country.receiveOrigins,
        selectedCountry: _selectedCountry,
        title: 'Envoyer depuis',
      ),
    );

    if (country != null) {
      setState(() {
        _selectedCountry = country;
      });
      _updateEstimate();
    }
  }

  String? _validateAmount(String? value) {
    final amountText = value?.replaceAll(',', '.').replaceAll(' ', '') ?? '';
    final amount = double.tryParse(amountText);

    if (amount == null || amount <= 0) {
      return 'Veuillez entrer un montant valide';
    }

    // Convertir en GNF pour verifier min/max
    final amountInGnf = ExchangeRateService.convert(
      amount: amount,
      fromCurrency: _selectedCountry.currency,
      toCurrency: 'GNF',
    );

    if (amountInGnf < ExchangeRateService.minAmountGnf) {
      final minInCurrency = ExchangeRateService.convert(
        amount: ExchangeRateService.minAmountGnf.toDouble(),
        fromCurrency: 'GNF',
        toCurrency: _selectedCountry.currency,
      );
      return 'Minimum: ${ExchangeRateService.formatAmount(minInCurrency, _selectedCountry.currency)}';
    }

    if (amountInGnf > ExchangeRateService.maxAmountGnf) {
      final maxInCurrency = ExchangeRateService.convert(
        amount: ExchangeRateService.maxAmountGnf.toDouble(),
        fromCurrency: 'GNF',
        toCurrency: _selectedCountry.currency,
      );
      return 'Maximum: ${ExchangeRateService.formatAmount(maxInCurrency, _selectedCountry.currency)}';
    }

    return null;
  }

  void _proceed() {
    if (!_formKey.currentState!.validate() || _estimate == null) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => TransferConfirmationPage(
          isSending: false,
          recipientName: _recipientNameController.text.trim(),
          recipientPhone: _recipientPhoneController.text.trim(),
          recipientCountry: _guinea,
          estimate: _estimate!,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Envoyer vers la Guinee'),
        backgroundColor: Colors.green.shade700,
        foregroundColor: Colors.white,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Pays d'envoi
            Text(
              'Pays d\'envoi',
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
              'Montant a envoyer (${_selectedCountry.currency})',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _amountController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              decoration: InputDecoration(
                hintText: '0.00',
                suffixText: _selectedCountry.currency,
                prefixIcon: const Icon(Icons.payments, size: 28),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Colors.grey.shade50,
              ),
              onChanged: (value) {
                _updateEstimate();
              },
              validator: _validateAmount,
            ),
            const SizedBox(height: 24),

            // Estimation
            if (_estimate != null) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.green.shade200),
                ),
                child: Column(
                  children: [
                    _EstimateRow(
                      label: 'Montant envoye',
                      value: ExchangeRateService.formatAmount(
                        _estimate!.amountSent,
                        _estimate!.currencySent,
                      ),
                    ),
                    const Divider(height: 16),
                    _EstimateRow(
                      label: 'Frais de transfert',
                      value: ExchangeRateService.formatAmount(
                        _estimate!.fees,
                        _estimate!.currencySent,
                      ),
                    ),
                    const Divider(height: 16),
                    _EstimateRow(
                      label: 'Total a payer',
                      value: ExchangeRateService.formatAmount(
                        _estimate!.total,
                        _estimate!.currencySent,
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
                      'Taux: 1 ${_estimate!.currencySent} = ${ExchangeRateService.formatAmount(_estimate!.exchangeRate, 'GNF')}',
                      style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],

            // Informations du destinataire
            Text(
              'Destinataire en Guinee',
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
                hintText: 'Ex: Mamadou Diallo',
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
                hintText: '620123456',
                prefixIcon: const Icon(Icons.phone),
                prefixText: '+224 ',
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
                  backgroundColor: Colors.green.shade700,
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
