import 'package:uuid/uuid.dart';

/// Type de transfert international
enum TransferType {
  send,    // Envoyer depuis Guinee
  receive, // Recevoir en Guinee
}

/// Statut du transfert
enum TransferStatus {
  pending,    // En attente
  processing, // En cours de traitement
  completed,  // Termine
  failed,     // Echoue
  cancelled,  // Annule
}

/// Methode de paiement/reception
enum TransferMethod {
  mobileMoney,  // Orange Money, MTN, Wave
  bankTransfer, // Virement bancaire
  cashPickup,   // Retrait en especes
}

/// Modele pour un transfert international
class InternationalTransfer {
  final String id;
  final TransferType type;
  final TransferStatus status;

  // Expediteur
  final String senderName;
  final String senderPhone;
  final String senderCountry;

  // Destinataire
  final String recipientName;
  final String recipientPhone;
  final String recipientCountry;

  // Montants
  final double amountSent;
  final String currencySent;
  final double amountReceived;
  final String currencyReceived;
  final double exchangeRate;
  final double fees;

  // Methode
  final TransferMethod method;
  final String? provider; // Orange Money, Wave, etc.

  // Reference
  final String? referenceCode;
  final String? providerTransactionId;

  // Dates
  final DateTime createdAt;
  final DateTime? completedAt;

  // Notes
  final String? note;

  InternationalTransfer({
    String? id,
    required this.type,
    this.status = TransferStatus.pending,
    required this.senderName,
    required this.senderPhone,
    required this.senderCountry,
    required this.recipientName,
    required this.recipientPhone,
    required this.recipientCountry,
    required this.amountSent,
    required this.currencySent,
    required this.amountReceived,
    required this.currencyReceived,
    required this.exchangeRate,
    required this.fees,
    required this.method,
    this.provider,
    this.referenceCode,
    this.providerTransactionId,
    DateTime? createdAt,
    this.completedAt,
    this.note,
  }) : id = id ?? const Uuid().v4(),
       createdAt = createdAt ?? DateTime.now();

  /// Montant total (montant envoye + frais)
  double get totalAmount => amountSent + fees;

  /// Copier avec modifications
  InternationalTransfer copyWith({
    TransferStatus? status,
    String? referenceCode,
    String? providerTransactionId,
    DateTime? completedAt,
  }) {
    return InternationalTransfer(
      id: id,
      type: type,
      status: status ?? this.status,
      senderName: senderName,
      senderPhone: senderPhone,
      senderCountry: senderCountry,
      recipientName: recipientName,
      recipientPhone: recipientPhone,
      recipientCountry: recipientCountry,
      amountSent: amountSent,
      currencySent: currencySent,
      amountReceived: amountReceived,
      currencyReceived: currencyReceived,
      exchangeRate: exchangeRate,
      fees: fees,
      method: method,
      provider: provider,
      referenceCode: referenceCode ?? this.referenceCode,
      providerTransactionId: providerTransactionId ?? this.providerTransactionId,
      createdAt: createdAt,
      completedAt: completedAt ?? this.completedAt,
      note: note,
    );
  }

  /// Convertir en Map pour la base de donnees
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type.name,
      'status': status.name,
      'sender_name': senderName,
      'sender_phone': senderPhone,
      'sender_country': senderCountry,
      'recipient_name': recipientName,
      'recipient_phone': recipientPhone,
      'recipient_country': recipientCountry,
      'amount_sent': amountSent,
      'currency_sent': currencySent,
      'amount_received': amountReceived,
      'currency_received': currencyReceived,
      'exchange_rate': exchangeRate,
      'fees': fees,
      'method': method.name,
      'provider': provider,
      'reference_code': referenceCode,
      'provider_transaction_id': providerTransactionId,
      'created_at': createdAt.toIso8601String(),
      'completed_at': completedAt?.toIso8601String(),
      'note': note,
    };
  }

  /// Creer depuis Map
  factory InternationalTransfer.fromMap(Map<String, dynamic> map) {
    return InternationalTransfer(
      id: map['id'] as String,
      type: TransferType.values.firstWhere((e) => e.name == map['type']),
      status: TransferStatus.values.firstWhere((e) => e.name == map['status']),
      senderName: map['sender_name'] as String,
      senderPhone: map['sender_phone'] as String,
      senderCountry: map['sender_country'] as String,
      recipientName: map['recipient_name'] as String,
      recipientPhone: map['recipient_phone'] as String,
      recipientCountry: map['recipient_country'] as String,
      amountSent: (map['amount_sent'] as num).toDouble(),
      currencySent: map['currency_sent'] as String,
      amountReceived: (map['amount_received'] as num).toDouble(),
      currencyReceived: map['currency_received'] as String,
      exchangeRate: (map['exchange_rate'] as num).toDouble(),
      fees: (map['fees'] as num).toDouble(),
      method: TransferMethod.values.firstWhere((e) => e.name == map['method']),
      provider: map['provider'] as String?,
      referenceCode: map['reference_code'] as String?,
      providerTransactionId: map['provider_transaction_id'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
      completedAt: map['completed_at'] != null
          ? DateTime.parse(map['completed_at'] as String)
          : null,
      note: map['note'] as String?,
    );
  }
}
