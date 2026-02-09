import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Page de demande de paiement
class PaymentRequestPage extends StatefulWidget {
  const PaymentRequestPage({super.key});

  @override
  State<PaymentRequestPage> createState() => _PaymentRequestPageState();
}

class _PaymentRequestPageState extends State<PaymentRequestPage> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  final _phoneController = TextEditingController();

  List<PaymentRequest> _pendingRequests = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadRequests();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _loadRequests() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString('payment_requests');
    if (data != null) {
      final list = json.decode(data) as List;
      _pendingRequests = list.map((e) => PaymentRequest.fromMap(e)).toList();
      setState(() {});
    }
  }

  Future<void> _saveRequests() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'payment_requests',
      json.encode(_pendingRequests.map((e) => e.toMap()).toList()),
    );
  }

  void _createRequest() {
    if (!_formKey.currentState!.validate()) return;

    final request = PaymentRequest(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      amount: int.parse(_amountController.text.replaceAll(' ', '')),
      note: _noteController.text.isEmpty ? null : _noteController.text,
      recipientPhone: _phoneController.text,
      createdAt: DateTime.now(),
      status: 'pending',
    );

    setState(() {
      _pendingRequests.insert(0, request);
    });
    _saveRequests();

    _showShareDialog(request);

    _amountController.clear();
    _noteController.clear();
    _phoneController.clear();
  }

  void _showShareDialog(PaymentRequest request) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.check_circle, color: Colors.green),
            SizedBox(width: 12),
            Text('Demande creee'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Demande de ${_formatAmount(request.amount)} GNF',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            if (request.note != null) ...[
              const SizedBox(height: 8),
              Text(request.note!, style: TextStyle(color: Colors.grey.shade600)),
            ],
            const SizedBox(height: 16),
            const Text('Partagez cette demande avec le payeur:'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Fermer'),
          ),
          ElevatedButton.icon(
            onPressed: () {
              _shareRequest(request);
              Navigator.pop(context);
            },
            icon: const Icon(Icons.share),
            label: const Text('Partager'),
          ),
        ],
      ),
    );
  }

  void _shareRequest(PaymentRequest request) {
    final message = '''
Demande de paiement PayGuinee

Montant: ${_formatAmount(request.amount)} GNF
${request.note != null ? 'Note: ${request.note}\n' : ''}
Code: ${request.id}

Payez via l'application PayGuinee ou cliquez sur ce lien:
https://payguinee.com/pay/${request.id}
''';

    Share.share(message, subject: 'Demande de paiement PayGuinee');
  }

  void _cancelRequest(PaymentRequest request) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Annuler la demande'),
        content: const Text('Voulez-vous annuler cette demande de paiement?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Non'),
          ),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _pendingRequests.removeWhere((r) => r.id == request.id);
              });
              _saveRequests();
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Annuler'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Demande de Paiement'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Formulaire
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Nouvelle demande',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Montant
                      TextFormField(
                        controller: _amountController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'Montant',
                          prefixIcon: const Icon(Icons.attach_money),
                          suffixText: 'GNF',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Veuillez entrer un montant';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      // Telephone du payeur (optionnel)
                      TextFormField(
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        decoration: InputDecoration(
                          labelText: 'Telephone du payeur (optionnel)',
                          prefixIcon: const Icon(Icons.phone),
                          prefixText: '+224 ',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Note
                      TextFormField(
                        controller: _noteController,
                        decoration: InputDecoration(
                          labelText: 'Note (optionnel)',
                          prefixIcon: const Icon(Icons.note),
                          hintText: 'Ex: Remboursement dejeuner',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        maxLines: 2,
                      ),
                      const SizedBox(height: 24),

                      // Bouton
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _isLoading ? null : _createRequest,
                          icon: const Icon(Icons.send),
                          label: const Text('Creer la demande'),
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Liste des demandes en attente
            if (_pendingRequests.isNotEmpty) ...[
              Text(
                'Demandes en attente',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              ..._pendingRequests.map((request) => _RequestCard(
                request: request,
                onShare: () => _shareRequest(request),
                onCancel: () => _cancelRequest(request),
              )),
            ],
          ],
        ),
      ),
    );
  }

  String _formatAmount(int amount) {
    return amount.toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (match) => '${match.group(1)} ',
    );
  }
}

class _RequestCard extends StatelessWidget {
  final PaymentRequest request;
  final VoidCallback onShare;
  final VoidCallback onCancel;

  const _RequestCard({
    required this.request,
    required this.onShare,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${_formatAmount(request.amount)} GNF',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: request.status == 'pending'
                        ? Colors.orange.shade100
                        : Colors.green.shade100,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    request.status == 'pending' ? 'En attente' : 'Paye',
                    style: TextStyle(
                      color: request.status == 'pending'
                          ? Colors.orange.shade800
                          : Colors.green.shade800,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            if (request.note != null) ...[
              const SizedBox(height: 8),
              Text(
                request.note!,
                style: TextStyle(color: Colors.grey.shade600),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Code: ${request.id.substring(request.id.length - 6)}',
                  style: TextStyle(
                    color: Colors.grey.shade500,
                    fontSize: 12,
                  ),
                ),
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.share, size: 20),
                      onPressed: onShare,
                      tooltip: 'Partager',
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 20, color: Colors.red),
                      onPressed: onCancel,
                      tooltip: 'Annuler',
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatAmount(int amount) {
    return amount.toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (match) => '${match.group(1)} ',
    );
  }
}

class PaymentRequest {
  final String id;
  final int amount;
  final String? note;
  final String? recipientPhone;
  final DateTime createdAt;
  final String status;

  PaymentRequest({
    required this.id,
    required this.amount,
    this.note,
    this.recipientPhone,
    required this.createdAt,
    required this.status,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'amount': amount,
    'note': note,
    'recipientPhone': recipientPhone,
    'createdAt': createdAt.toIso8601String(),
    'status': status,
  };

  factory PaymentRequest.fromMap(Map<String, dynamic> map) => PaymentRequest(
    id: map['id'],
    amount: map['amount'],
    note: map['note'],
    recipientPhone: map['recipientPhone'],
    createdAt: DateTime.parse(map['createdAt']),
    status: map['status'],
  );
}
