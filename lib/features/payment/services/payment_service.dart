import 'dart:async';
import 'package:uuid/uuid.dart';
import '../../../data/models/payment.dart';
import '../../../data/repositories/payment_repository.dart';
import '../providers/payment_provider_interface.dart';
import '../providers/orange_money_provider.dart';
import '../providers/mtn_momo_provider.dart';
import '../../../core/errors/payment_errors.dart';

/// Payment service that orchestrates payment operations
class PaymentService {
  final PaymentRepository _repository;
  final Map<PaymentProvider, PaymentProviderInterface> _providers = {};
  final Uuid _uuid = const Uuid();

  // Status polling configuration
  static const Duration _pollingInterval = Duration(seconds: 5);
  static const Duration _maxPollingDuration = Duration(minutes: 5);

  PaymentService({PaymentRepository? repository})
      : _repository = repository ?? PaymentRepository() {
    _initializeProviders();
  }

  void _initializeProviders() {
    _providers[PaymentProvider.orangeMoney] = OrangeMoneyProvider();
    _providers[PaymentProvider.mtnMomo] = MtnMomoProvider();
  }

  /// Get a specific provider
  PaymentProviderInterface? getProvider(PaymentProvider type) {
    return _providers[type];
  }

  /// Get all available providers
  Future<List<PaymentProviderInterface>> getAvailableProviders() async {
    final available = <PaymentProviderInterface>[];
    for (final provider in _providers.values) {
      if (await provider.isAvailable()) {
        available.add(provider);
      }
    }
    return available;
  }

  /// Initiate a new payment
  Future<Payment> initiatePayment(PaymentRequest request) async {
    // Validate provider
    final provider = _providers[request.provider];
    if (provider == null) {
      throw PaymentException(
        code: 'INVALID_PROVIDER',
        message: 'Fournisseur de paiement invalide',
      );
    }

    // Validate amount
    if (request.amount < provider.minAmount ||
        request.amount > provider.maxAmount) {
      throw InvalidAmountException(
        amount: request.amount,
        minAmount: provider.minAmount,
        maxAmount: provider.maxAmount,
      );
    }

    // Validate phone number if provided
    if (request.phoneNumber != null &&
        !provider.validatePhoneNumber(request.phoneNumber!)) {
      throw InvalidPhoneNumberException(
        phoneNumber: request.phoneNumber!,
        provider: request.provider,
      );
    }

    // Create payment record
    final payment = Payment(
      id: _uuid.v4(),
      saleId: request.saleId,
      provider: request.provider,
      amount: request.amount,
      currency: request.currency,
      paymentMethod: request.method,
      phoneNumber: request.phoneNumber != null
          ? provider.formatPhoneNumber(request.phoneNumber!)
          : null,
      createdAt: DateTime.now(),
    );

    // Save to database
    await _repository.create(payment);

    // Initiate payment with provider
    try {
      final result = await provider.initiatePayment(request);

      // Update payment with result
      final updatedPayment = await _repository.updateStatus(
        id: payment.id,
        status: result.status,
        providerTxId: result.providerTxId,
        errorCode: result.errorCode,
        errorMessage: result.errorMessage,
      );

      return updatedPayment ?? payment;
    } catch (e) {
      // Update payment status on failure
      await _repository.updateStatus(
        id: payment.id,
        status: PaymentStatus.failed,
        errorCode: 'INITIATION_FAILED',
        errorMessage: e.toString(),
      );
      rethrow;
    }
  }

  /// Generate USSD code for manual payment
  String generateUssdCode(PaymentRequest request) {
    final provider = _providers[request.provider];
    if (provider == null) {
      throw PaymentException(
        code: 'INVALID_PROVIDER',
        message: 'Fournisseur de paiement invalide',
      );
    }
    return provider.generateUssdCode(request);
  }

  /// Check payment status
  Future<Payment?> checkStatus(String paymentId) async {
    final payment = await _repository.getById(paymentId);
    if (payment == null) return null;

    // Don't check if already terminal
    if (payment.status.isTerminal) return payment;

    final provider = _providers[payment.provider];
    if (provider == null || payment.providerTxId == null) {
      return payment;
    }

    try {
      final result = await provider.checkStatus(payment.providerTxId!);

      return await _repository.updateStatus(
        id: payment.id,
        status: result.status,
        providerTxId: result.providerTxId,
        errorCode: result.errorCode,
        errorMessage: result.errorMessage,
        completedAt: result.completedAt,
      );
    } catch (e) {
      // Status check failed, return existing payment
      return payment;
    }
  }

  /// Poll payment status until terminal or timeout
  Stream<Payment> pollStatus(String paymentId) async* {
    final startTime = DateTime.now();

    while (true) {
      final payment = await checkStatus(paymentId);

      if (payment == null) {
        throw PaymentException(
          code: 'PAYMENT_NOT_FOUND',
          message: 'Paiement non trouvé',
        );
      }

      yield payment;

      // Stop if terminal status
      if (payment.status.isTerminal) break;

      // Stop if timeout
      if (DateTime.now().difference(startTime) > _maxPollingDuration) {
        // Mark as timeout
        final timeoutPayment = await _repository.updateStatus(
          id: paymentId,
          status: PaymentStatus.failed,
          errorCode: 'TIMEOUT',
          errorMessage: 'Le délai de paiement a expiré',
        );
        if (timeoutPayment != null) yield timeoutPayment;
        break;
      }

      await Future.delayed(_pollingInterval);
    }
  }

  /// Cancel a pending payment
  Future<Payment?> cancelPayment(String paymentId) async {
    final payment = await _repository.getById(paymentId);
    if (payment == null) return null;

    if (payment.status != PaymentStatus.pending &&
        payment.status != PaymentStatus.processing) {
      throw PaymentException(
        code: 'CANNOT_CANCEL',
        message: 'Ce paiement ne peut pas être annulé',
      );
    }

    return await _repository.updateStatus(
      id: paymentId,
      status: PaymentStatus.cancelled,
      errorCode: 'USER_CANCELLED',
      errorMessage: 'Paiement annulé par l\'utilisateur',
    );
  }

  /// Get payment by ID
  Future<Payment?> getPayment(String paymentId) async {
    return await _repository.getById(paymentId);
  }

  /// Get all payments for a sale
  Future<List<Payment>> getPaymentsForSale(String saleId) async {
    return await _repository.getBySaleId(saleId);
  }

  /// Get pending payments
  Future<List<Payment>> getPendingPayments() async {
    return await _repository.getPending();
  }

  /// Get unsynced payments for sync
  Future<List<Payment>> getUnsyncedPayments() async {
    return await _repository.getUnsynced();
  }

  /// Mark payments as synced
  Future<void> markPaymentsSynced(List<String> paymentIds) async {
    await _repository.markMultipleSynced(paymentIds);
  }

  /// Validate phone number for a provider
  bool validatePhoneNumber(String phoneNumber, PaymentProvider providerType) {
    final provider = _providers[providerType];
    return provider?.validatePhoneNumber(phoneNumber) ?? false;
  }

  /// Detect provider from phone number
  PaymentProvider? detectProviderFromPhone(String phoneNumber) {
    for (final entry in _providers.entries) {
      if (entry.value.validatePhoneNumber(phoneNumber)) {
        return entry.key;
      }
    }
    return null;
  }
}
