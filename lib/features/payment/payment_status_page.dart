import 'dart:async';
import 'package:flutter/material.dart';
import '../../data/models/payment.dart';
import 'services/payment_service.dart';

/// Page displaying payment status with real-time polling
class PaymentStatusPage extends StatefulWidget {
  final String paymentId;
  final PaymentService? paymentService;
  final VoidCallback? onSuccess;
  final VoidCallback? onFailure;
  final VoidCallback? onCancel;

  const PaymentStatusPage({
    super.key,
    required this.paymentId,
    this.paymentService,
    this.onSuccess,
    this.onFailure,
    this.onCancel,
  });

  @override
  State<PaymentStatusPage> createState() => _PaymentStatusPageState();
}

class _PaymentStatusPageState extends State<PaymentStatusPage>
    with SingleTickerProviderStateMixin {
  late final PaymentService _paymentService;
  late final AnimationController _animationController;
  StreamSubscription<Payment>? _statusSubscription;
  Payment? _payment;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _paymentService = widget.paymentService ?? PaymentService();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
    _startPolling();
  }

  @override
  void dispose() {
    _statusSubscription?.cancel();
    _animationController.dispose();
    super.dispose();
  }

  void _startPolling() {
    _statusSubscription = _paymentService
        .pollStatus(widget.paymentId)
        .listen(
          (payment) {
            setState(() {
              _payment = payment;
              _isLoading = false;
            });

            if (payment.status == PaymentStatus.completed) {
              _animationController.stop();
              widget.onSuccess?.call();
            } else if (payment.status == PaymentStatus.failed) {
              _animationController.stop();
              widget.onFailure?.call();
            } else if (payment.status == PaymentStatus.cancelled) {
              _animationController.stop();
              widget.onCancel?.call();
            }
          },
          onError: (error) {
            setState(() {
              _error = error.toString();
              _isLoading = false;
            });
            _animationController.stop();
          },
        );
  }

  Future<void> _cancelPayment() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Annuler le paiement'),
        content: const Text('Voulez-vous vraiment annuler ce paiement ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Non'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Oui'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _paymentService.cancelPayment(widget.paymentId);
      widget.onCancel?.call();
    }
  }

  Future<void> _retry() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    _animationController.repeat();
    _startPolling();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Statut du paiement'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: _buildContent(),
                ),
              ),
              _buildActions(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContent() {
    if (_error != null) {
      return _ErrorContent(
        message: _error!,
        onRetry: _retry,
      );
    }

    if (_isLoading || _payment == null) {
      return _LoadingContent(animation: _animationController);
    }

    return _StatusContent(
      payment: _payment!,
      animation: _animationController,
    );
  }

  Widget _buildActions() {
    if (_payment == null) return const SizedBox.shrink();

    final status = _payment!.status;

    if (status == PaymentStatus.completed) {
      return SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: () => Navigator.pop(context, true),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.green,
            padding: const EdgeInsets.symmetric(vertical: 16),
          ),
          child: const Text('Terminé'),
        ),
      );
    }

    if (status == PaymentStatus.failed || status == PaymentStatus.cancelled) {
      return Column(
        children: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _retry,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: const Text('Réessayer'),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => Navigator.pop(context, false),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: const Text('Fermer'),
            ),
          ),
        ],
      );
    }

    // Pending or processing
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton(
        onPressed: _cancelPayment,
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 16),
          foregroundColor: Colors.red,
        ),
        child: const Text('Annuler le paiement'),
      ),
    );
  }
}

class _LoadingContent extends StatelessWidget {
  final AnimationController animation;

  const _LoadingContent({required this.animation});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        RotationTransition(
          turns: animation,
          child: Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: Theme.of(context).primaryColor,
                width: 4,
              ),
            ),
            child: Icon(
              Icons.sync,
              size: 48,
              color: Theme.of(context).primaryColor,
            ),
          ),
        ),
        const SizedBox(height: 32),
        const Text(
          'En attente de confirmation...',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Veuillez confirmer le paiement sur votre téléphone',
          style: TextStyle(
            color: Colors.grey.shade600,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class _StatusContent extends StatelessWidget {
  final Payment payment;
  final AnimationController animation;

  const _StatusContent({
    required this.payment,
    required this.animation,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildStatusIcon(context),
        const SizedBox(height: 32),
        Text(
          _statusTitle,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _statusDescription,
          style: TextStyle(
            fontSize: 16,
            color: Colors.grey.shade600,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        _buildAmountCard(context),
        if (payment.errorMessage != null) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.red.shade50,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(Icons.error_outline, color: Colors.red.shade700),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    payment.errorMessage!,
                    style: TextStyle(color: Colors.red.shade700),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildStatusIcon(BuildContext context) {
    switch (payment.status) {
      case PaymentStatus.completed:
        return Container(
          width: 100,
          height: 100,
          decoration: BoxDecoration(
            color: Colors.green.shade100,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.check_circle,
            size: 60,
            color: Colors.green,
          ),
        );
      case PaymentStatus.failed:
        return Container(
          width: 100,
          height: 100,
          decoration: BoxDecoration(
            color: Colors.red.shade100,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.cancel,
            size: 60,
            color: Colors.red,
          ),
        );
      case PaymentStatus.cancelled:
        return Container(
          width: 100,
          height: 100,
          decoration: BoxDecoration(
            color: Colors.orange.shade100,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.block,
            size: 60,
            color: Colors.orange,
          ),
        );
      case PaymentStatus.pending:
      case PaymentStatus.processing:
        return RotationTransition(
          turns: animation,
          child: Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: Theme.of(context).primaryColor,
                width: 4,
              ),
            ),
            child: Icon(
              Icons.sync,
              size: 48,
              color: Theme.of(context).primaryColor,
            ),
          ),
        );
    }
  }

  String get _statusTitle {
    switch (payment.status) {
      case PaymentStatus.completed:
        return 'Paiement réussi !';
      case PaymentStatus.failed:
        return 'Paiement échoué';
      case PaymentStatus.cancelled:
        return 'Paiement annulé';
      case PaymentStatus.pending:
        return 'En attente';
      case PaymentStatus.processing:
        return 'En cours de traitement';
    }
  }

  String get _statusDescription {
    switch (payment.status) {
      case PaymentStatus.completed:
        return 'Votre paiement a été effectué avec succès';
      case PaymentStatus.failed:
        return 'Le paiement n\'a pas pu être complété';
      case PaymentStatus.cancelled:
        return 'Le paiement a été annulé';
      case PaymentStatus.pending:
        return 'Veuillez confirmer le paiement sur votre téléphone';
      case PaymentStatus.processing:
        return 'Le paiement est en cours de traitement';
    }
  }

  Widget _buildAmountCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            'Montant',
            style: TextStyle(
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            payment.formattedAmount,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            payment.provider.displayName,
            style: TextStyle(
              color: Colors.grey.shade600,
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorContent extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorContent({
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 100,
          height: 100,
          decoration: BoxDecoration(
            color: Colors.red.shade100,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.error_outline,
            size: 60,
            color: Colors.red,
          ),
        ),
        const SizedBox(height: 32),
        const Text(
          'Erreur',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          message,
          style: TextStyle(
            color: Colors.grey.shade600,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        ElevatedButton.icon(
          onPressed: onRetry,
          icon: const Icon(Icons.refresh),
          label: const Text('Réessayer'),
        ),
      ],
    );
  }
}
