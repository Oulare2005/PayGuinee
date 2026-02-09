import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../data/models/payment.dart';
import 'services/payment_service.dart';
import 'ussd_launcher.dart';
import 'widgets/payment_method_selector.dart';
import 'payment_status_page.dart';

/// QR Scanner page for payment
class ScanQrPage extends StatefulWidget {
  final String saleId;
  final int amount;
  final String? merchantCode;
  final PaymentService? paymentService;

  const ScanQrPage({
    super.key,
    required this.saleId,
    required this.amount,
    this.merchantCode,
    this.paymentService,
  });

  @override
  State<ScanQrPage> createState() => _ScanQrPageState();
}

class _ScanQrPageState extends State<ScanQrPage> {
  late final PaymentService _paymentService;
  final MobileScannerController _scannerController = MobileScannerController();

  bool _isScanning = true;
  bool _isProcessing = false;
  Map<String, dynamic>? _scannedData;
  PaymentProvider? _selectedProvider;
  PaymentMethod _selectedMethod = PaymentMethod.ussd;

  @override
  void initState() {
    super.initState();
    _paymentService = widget.paymentService ?? PaymentService();
  }

  @override
  void dispose() {
    _scannerController.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (!_isScanning || _isProcessing) return;

    final barcode = capture.barcodes.firstOrNull;
    if (barcode == null || barcode.rawValue == null) return;

    setState(() => _isScanning = false);
    _scannerController.stop();

    _processQrCode(barcode.rawValue!);
  }

  void _processQrCode(String rawValue) {
    try {
      // Try to parse as JSON
      final data = json.decode(rawValue) as Map<String, dynamic>;
      setState(() {
        _scannedData = data;
      });

      // Auto-detect provider from data if available
      if (data['provider'] != null) {
        final providerValue = data['provider'] as String;
        if (providerValue == 'orange_money') {
          _selectedProvider = PaymentProvider.orangeMoney;
        } else if (providerValue == 'mtn_momo') {
          _selectedProvider = PaymentProvider.mtnMomo;
        }
      }
    } catch (e) {
      // Not JSON, might be a simple USSD code or merchant code
      setState(() {
        _scannedData = {
          'merchant_code': rawValue,
          'raw': rawValue,
        };
      });
    }
  }

  void _resetScanner() {
    setState(() {
      _isScanning = true;
      _scannedData = null;
      _selectedProvider = null;
    });
    _scannerController.start();
  }

  Future<void> _processPayment() async {
    if (_selectedProvider == null || _isProcessing) return;

    setState(() => _isProcessing = true);

    try {
      final merchantCode =
          _scannedData?['merchant_code'] ?? widget.merchantCode ?? '';

      final request = PaymentRequest(
        saleId: widget.saleId,
        amount: widget.amount,
        provider: _selectedProvider!,
        method: _selectedMethod,
        merchantCode: merchantCode,
      );

      if (_selectedMethod == PaymentMethod.ussd) {
        // Generate and launch USSD
        final ussdCode = _paymentService.generateUssdCode(request);
        final result = await UssdLauncher.launchUssdForProvider(
          ussdCode,
          _selectedProvider!,
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                result.isDial
                    ? 'Appuyez sur le bouton d\'appel pour exécuter'
                    : 'Code USSD lancé',
              ),
              duration: const Duration(seconds: 3),
            ),
          );

          // Navigate to status page to wait for confirmation
          _navigateToStatusPage();
        }
      } else {
        // API-based payment (QR or Push)
        final payment = await _paymentService.initiatePayment(request);

        if (mounted) {
          _navigateToStatusPage(paymentId: payment.id);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur: ${e.toString()}'),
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

  void _navigateToStatusPage({String? paymentId}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PaymentStatusPage(
          paymentId: paymentId ?? widget.saleId,
          paymentService: _paymentService,
          onSuccess: () {
            Navigator.of(context).popUntil((route) => route.isFirst);
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Paiement réussi !'),
                backgroundColor: Colors.green,
              ),
            );
          },
          onFailure: () {
            // Stay on status page to show error
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scanner QR'),
        centerTitle: true,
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
          // Scanner or scanned content
          Expanded(
            flex: 2,
            child: _isScanning ? _buildScanner() : _buildScannedContent(),
          ),

          // Payment options
          if (!_isScanning && _scannedData != null)
            Expanded(
              flex: 3,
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
        // Scan overlay
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: Colors.transparent),
          ),
          child: Center(
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                border: Border.all(
                  color: Theme.of(context).primaryColor,
                  width: 3,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
        // Instructions
        Positioned(
          bottom: 24,
          left: 24,
          right: 24,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha:0.7),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              'Placez le code QR dans le cadre',
              style: TextStyle(color: Colors.white),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildScannedContent() {
    return Container(
      color: Colors.grey.shade100,
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.qr_code_scanner,
            size: 64,
            color: Colors.green,
          ),
          const SizedBox(height: 16),
          const Text(
            'Code QR scanné',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          if (_scannedData?['merchant_code'] != null)
            Text(
              'Code marchand: ${_scannedData!['merchant_code']}',
              style: TextStyle(color: Colors.grey.shade600),
            ),
        ],
      ),
    );
  }

  Widget _buildPaymentOptions() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha:0.1),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Amount display
          Center(
            child: Column(
              children: [
                const Text('Montant à payer'),
                const SizedBox(height: 4),
                Text(
                  '${widget.amount} GNF',
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Provider selection
          const Text(
            'Choisir le mode de paiement',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 12),
          PaymentProviderButtons(
            selectedProvider: _selectedProvider,
            onSelected: (provider) {
              setState(() => _selectedProvider = provider);
            },
          ),
          const SizedBox(height: 24),

          // Method selection
          if (_selectedProvider != null) ...[
            const Text(
              'Méthode',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _MethodChip(
                  label: 'USSD',
                  icon: Icons.dialpad,
                  isSelected: _selectedMethod == PaymentMethod.ussd,
                  onTap: () => setState(() => _selectedMethod = PaymentMethod.ussd),
                ),
                const SizedBox(width: 8),
                _MethodChip(
                  label: 'Push',
                  icon: Icons.notifications,
                  isSelected: _selectedMethod == PaymentMethod.push,
                  onTap: () => setState(() => _selectedMethod = PaymentMethod.push),
                ),
              ],
            ),
          ],

          const Spacer(),

          // Pay button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed:
                  (_selectedProvider != null && !_isProcessing)
                      ? _processPayment
                      : null,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                backgroundColor: _selectedProvider == PaymentProvider.orangeMoney
                    ? Colors.orange
                    : Colors.yellow.shade700,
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
                      'Payer',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MethodChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _MethodChip({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? Theme.of(context).primaryColor.withValues(alpha:0.1)
              : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? Theme.of(context).primaryColor
                : Colors.grey.shade300,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 18,
              color: isSelected
                  ? Theme.of(context).primaryColor
                  : Colors.grey.shade600,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: isSelected
                    ? Theme.of(context).primaryColor
                    : Colors.grey.shade600,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
