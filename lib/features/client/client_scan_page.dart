import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';
import '../../data/models/payment.dart';
import '../payment/ussd_launcher.dart';
import '../payment/config/orange_money_config.dart';
import '../payment/config/mtn_momo_config.dart';
import '../wallet/providers/wallet_provider.dart';

/// Page de scan QR pour le client
class ClientScanPage extends StatefulWidget {
  const ClientScanPage({super.key});

  @override
  State<ClientScanPage> createState() => _ClientScanPageState();
}

class _ClientScanPageState extends State<ClientScanPage> {
  final MobileScannerController _scannerController = MobileScannerController();

  bool _isScanning = true;
  bool _isProcessing = false;
  Map<String, dynamic>? _paymentData;
  PaymentProvider? _selectedProvider;
  bool _useWallet = false;

  @override
  void dispose() {
    _scannerController.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (!_isScanning || _isProcessing) return;

    final barcode = capture.barcodes.firstOrNull;
    if (barcode == null || barcode.rawValue == null) return;

    _processQrCode(barcode.rawValue!);
  }

  void _processQrCode(String rawValue) {
    try {
      final data = json.decode(rawValue) as Map<String, dynamic>;

      // Vérifier que c'est un QR PayGuinée valide
      if (data['type'] != 'payguinee_payment') {
        _showError('QR Code invalide. Ce n\'est pas un QR PayGuinée.');
        return;
      }

      setState(() {
        _isScanning = false;
        _paymentData = data;
      });
      _scannerController.stop();
    } catch (e) {
      _showError('QR Code invalide. Impossible de lire les données.');
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  void _resetScanner() {
    setState(() {
      _isScanning = true;
      _paymentData = null;
      _selectedProvider = null;
      _useWallet = false;
    });
    _scannerController.start();
  }

  String _formatAmount(int amount) {
    final str = amount.toString();
    final buffer = StringBuffer();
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

  Future<void> _processPayment() async {
    if (_paymentData == null || _isProcessing) {
      return;
    }

    // Paiement par portefeuille
    if (_useWallet) {
      await _processWalletPayment();
      return;
    }

    if (_selectedProvider == null) {
      return;
    }

    setState(() => _isProcessing = true);

    try {
      final merchant = _paymentData!['merchant'] as Map<String, dynamic>;
      final payment = _paymentData!['payment'] as Map<String, dynamic>;

      final merchantCode = merchant['code'] as String;
      final amount = payment['amount'] as int;

      // Générer le code USSD
      String ussdCode;
      if (_selectedProvider == PaymentProvider.orangeMoney) {
        ussdCode = '${OrangeMoneyConfig.ussdMerchantPayment}$merchantCode*$amount#';
      } else {
        ussdCode = '${MtnMomoConfig.ussdMerchantPayment}$merchantCode*$amount#';
      }

      // Lancer le code USSD
      final result = await UssdLauncher.launchUssd(ussdCode);

      if (mounted) {
        if (result.success) {
          // Afficher la page de confirmation
          _showPaymentInitiated(ussdCode, requiresUserAction: result.requiresUserAction);
        } else {
          _showError(result.error ?? 'Erreur lors du lancement USSD');
        }
      }
    } catch (e) {
      if (mounted) {
        _showError('Erreur: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  Future<void> _processWalletPayment() async {
    setState(() => _isProcessing = true);

    try {
      final merchant = _paymentData!['merchant'] as Map<String, dynamic>;
      final payment = _paymentData!['payment'] as Map<String, dynamic>;

      final merchantCode = merchant['code'] as String;
      final merchantName = merchant['name'] as String;
      final amount = payment['amount'] as int;

      final provider = context.read<WalletProvider>();

      if (!provider.hasSufficientBalance(amount)) {
        _showError('Solde insuffisant dans votre portefeuille');
        return;
      }

      final success = await provider.payMerchant(
        amount: amount,
        merchantCode: merchantCode,
        merchantName: merchantName,
      );

      if (success) {
        _showWalletPaymentSuccess(merchantName, amount);
      } else {
        _showError(provider.error ?? 'Erreur lors du paiement');
      }
    } catch (e) {
      _showError('Erreur: $e');
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  void _showWalletPaymentSuccess(String merchantName, int amount) {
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
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('${_formatAmount(amount)} GNF'),
            const SizedBox(height: 8),
            Text('payes a $merchantName'),
            const SizedBox(height: 8),
            Text(
              'depuis votre portefeuille PayGuinee',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context, true);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showPaymentInitiated(String ussdCode, {bool requiresUserAction = false}) {
    final merchant = _paymentData!['merchant'] as Map<String, dynamic>;
    final payment = _paymentData!['payment'] as Map<String, dynamic>;
    final isIOS = Platform.isIOS;

    showModalBottomSheet(
      context: context,
      isDismissible: false,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: isIOS ? Colors.blue.shade100 : Colors.green.shade100,
                shape: BoxShape.circle,
              ),
              child: Icon(
                isIOS ? Icons.phone_forwarded : Icons.phone_in_talk,
                color: isIOS ? Colors.blue.shade700 : Colors.green.shade700,
                size: 32,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              isIOS ? "App Téléphone ouverte" : 'Code USSD lancé !',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isIOS
                  ? "Appuyez sur 'Appeler' pour lancer le paiement, puis entrez votre code PIN"
                  : 'Entrez votre code PIN pour confirmer le paiement',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade600),
            ),
            // iOS specific notice
            if (isIOS) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.amber.shade200),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.amber.shade700, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        "Sur iPhone, vous devez appuyer sur 'Appeler' manuellement",
                        style: TextStyle(
                          color: Colors.amber.shade800,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 24),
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
                      Text('Marchand', style: TextStyle(color: Colors.grey.shade600)),
                      Text(
                        merchant['name'] as String,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Montant', style: TextStyle(color: Colors.grey.shade600)),
                      Text(
                        '${_formatAmount(payment['amount'] as int)} GNF',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      _resetScanner();
                    },
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: const Text('Annuler'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      Navigator.pop(context, true); // Retour avec succès
                    },
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      backgroundColor: Colors.green,
                    ),
                    child: const Text('Terminé'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scanner pour payer'),
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Colors.white,
        actions: [
          if (!_isScanning)
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: _resetScanner,
              tooltip: 'Scanner à nouveau',
            ),
        ],
      ),
      body: Column(
        children: [
          // Scanner ou résultat
          Expanded(
            flex: _isScanning ? 3 : 1,
            child: _isScanning ? _buildScanner() : _buildPaymentInfo(),
          ),

          // Sélection du provider si QR scanné
          if (!_isScanning && _paymentData != null)
            Expanded(
              flex: 2,
              child: _buildPaymentOptions(),
            ),
        ],
      ),
    );
  }

  Widget _buildScanner() {
    return Stack(
      children: [
        MobileScanner(
          controller: _scannerController,
          onDetect: _onDetect,
        ),
        // Overlay avec cadre
        Container(
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha:0.5),
          ),
          child: Center(
            child: Container(
              width: 280,
              height: 280,
              decoration: BoxDecoration(
                border: Border.all(
                  color: Colors.white,
                  width: 3,
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(13),
                child: Container(
                  color: Colors.transparent,
                ),
              ),
            ),
          ),
        ),
        // Coins du cadre
        Center(
          child: SizedBox(
            width: 280,
            height: 280,
            child: Stack(
              children: [
                // Coin haut gauche
                Positioned(
                  top: 0,
                  left: 0,
                  child: _buildCorner(true, true),
                ),
                // Coin haut droit
                Positioned(
                  top: 0,
                  right: 0,
                  child: _buildCorner(true, false),
                ),
                // Coin bas gauche
                Positioned(
                  bottom: 0,
                  left: 0,
                  child: _buildCorner(false, true),
                ),
                // Coin bas droit
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: _buildCorner(false, false),
                ),
              ],
            ),
          ),
        ),
        // Instructions
        Positioned(
          bottom: 40,
          left: 24,
          right: 24,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha:0.7),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Column(
              children: [
                Icon(Icons.qr_code_scanner, color: Colors.white, size: 32),
                SizedBox(height: 8),
                Text(
                  'Scannez le QR Code du marchand',
                  style: TextStyle(color: Colors.white, fontSize: 16),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCorner(bool isTop, bool isLeft) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        border: Border(
          top: isTop
              ? const BorderSide(color: Colors.green, width: 4)
              : BorderSide.none,
          bottom: !isTop
              ? const BorderSide(color: Colors.green, width: 4)
              : BorderSide.none,
          left: isLeft
              ? const BorderSide(color: Colors.green, width: 4)
              : BorderSide.none,
          right: !isLeft
              ? const BorderSide(color: Colors.green, width: 4)
              : BorderSide.none,
        ),
      ),
    );
  }

  Widget _buildPaymentInfo() {
    final merchant = _paymentData!['merchant'] as Map<String, dynamic>;
    final payment = _paymentData!['payment'] as Map<String, dynamic>;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Theme.of(context).colorScheme.primary,
            Theme.of(context).colorScheme.primary.withValues(alpha:0.8),
          ],
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.check_circle,
            color: Colors.white,
            size: 48,
          ),
          const SizedBox(height: 12),
          Text(
            merchant['name'] as String,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${_formatAmount(payment['amount'] as int)} GNF',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 36,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (payment['description'] != null &&
              (payment['description'] as String).isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              payment['description'] as String,
              style: const TextStyle(color: Colors.white70),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPaymentOptions() {
    final walletProvider = context.watch<WalletProvider>();

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Choisir le mode de paiement',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),

          // Option Portefeuille PayGuinee
          _PaymentProviderButton(
            name: 'Portefeuille PayGuinee',
            color: Colors.green,
            icon: 'PG',
            subtitle: 'Solde: ${walletProvider.formattedBalanceWithCurrency}',
            isSelected: _useWallet,
            onTap: () {
              setState(() {
                _useWallet = true;
                _selectedProvider = null;
              });
            },
          ),
          const SizedBox(height: 12),

          // Boutons Orange Money et MTN
          Row(
            children: [
              Expanded(
                child: _PaymentProviderButton(
                  name: 'Orange Money',
                  color: Colors.orange,
                  icon: 'OM',
                  isSelected: _selectedProvider == PaymentProvider.orangeMoney && !_useWallet,
                  onTap: () {
                    setState(() {
                      _selectedProvider = PaymentProvider.orangeMoney;
                      _useWallet = false;
                    });
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _PaymentProviderButton(
                  name: 'MTN MoMo',
                  color: Colors.yellow.shade700,
                  icon: 'MTN',
                  isSelected: _selectedProvider == PaymentProvider.mtnMomo && !_useWallet,
                  onTap: () {
                    setState(() {
                      _selectedProvider = PaymentProvider.mtnMomo;
                      _useWallet = false;
                    });
                  },
                ),
              ),
            ],
          ),

          const Spacer(),

          // Bouton Confirmer
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: ((_selectedProvider != null || _useWallet) && !_isProcessing)
                  ? _processPayment
                  : null,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                backgroundColor: _useWallet
                    ? Colors.green
                    : _selectedProvider == PaymentProvider.orangeMoney
                        ? Colors.orange
                        : _selectedProvider == PaymentProvider.mtnMomo
                            ? Colors.yellow.shade700
                            : null,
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
                      'Confirmer le paiement',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PaymentProviderButton extends StatelessWidget {
  final String name;
  final Color color;
  final String icon;
  final String? subtitle;
  final bool isSelected;
  final VoidCallback onTap;

  const _PaymentProviderButton({
    required this.name,
    required this.color,
    required this.icon,
    this.subtitle,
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
          color: isSelected ? color.withValues(alpha:0.15) : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? color : Colors.grey.shade300,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Text(
                  icon,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              name,
              style: TextStyle(
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: isSelected ? color : Colors.black87,
              ),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 4),
              Text(
                subtitle!,
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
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
