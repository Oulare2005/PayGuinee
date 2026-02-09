import 'dart:io';
import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:intl/intl.dart';

/// Service de generation de recus PDF
class PdfService {
  static final PdfService _instance = PdfService._internal();
  factory PdfService() => _instance;
  PdfService._internal();

  /// Generer un recu de paiement
  Future<File> generatePaymentReceipt({
    required String transactionId,
    required String merchantName,
    required String merchantCode,
    required int amount,
    required String currency,
    required DateTime date,
    required String paymentMethod,
    required String status,
    String? customerName,
    String? customerPhone,
    String? description,
  }) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a5,
        margin: const pw.EdgeInsets.all(20),
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Header
              pw.Center(
                child: pw.Column(
                  children: [
                    pw.Container(
                      width: 60,
                      height: 60,
                      decoration: pw.BoxDecoration(
                        color: PdfColors.green,
                        borderRadius: pw.BorderRadius.circular(12),
                      ),
                      child: pw.Center(
                        child: pw.Text(
                          'PG',
                          style: pw.TextStyle(
                            color: PdfColors.white,
                            fontSize: 24,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    pw.SizedBox(height: 10),
                    pw.Text(
                      'PayGuinee',
                      style: pw.TextStyle(
                        fontSize: 24,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.green800,
                      ),
                    ),
                    pw.Text(
                      'Recu de Paiement',
                      style: const pw.TextStyle(
                        fontSize: 14,
                        color: PdfColors.grey700,
                      ),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 20),
              pw.Divider(color: PdfColors.grey300),
              pw.SizedBox(height: 15),

              // Transaction ID
              _buildInfoRow('N° Transaction', transactionId),
              _buildInfoRow('Date', DateFormat('dd/MM/yyyy HH:mm').format(date)),
              _buildInfoRow('Statut', status),
              pw.SizedBox(height: 15),
              pw.Divider(color: PdfColors.grey300),
              pw.SizedBox(height: 15),

              // Merchant Info
              pw.Text(
                'Marchand',
                style: pw.TextStyle(
                  fontSize: 12,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.grey700,
                ),
              ),
              pw.SizedBox(height: 5),
              _buildInfoRow('Nom', merchantName),
              _buildInfoRow('Code', merchantCode),
              pw.SizedBox(height: 15),

              // Customer Info
              if (customerName != null || customerPhone != null) ...[
                pw.Text(
                  'Client',
                  style: pw.TextStyle(
                    fontSize: 12,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.grey700,
                  ),
                ),
                pw.SizedBox(height: 5),
                if (customerName != null) _buildInfoRow('Nom', customerName),
                if (customerPhone != null) _buildInfoRow('Telephone', customerPhone),
                pw.SizedBox(height: 15),
              ],

              pw.Divider(color: PdfColors.grey300),
              pw.SizedBox(height: 15),

              // Amount
              pw.Center(
                child: pw.Column(
                  children: [
                    pw.Text(
                      'Montant',
                      style: const pw.TextStyle(
                        fontSize: 14,
                        color: PdfColors.grey700,
                      ),
                    ),
                    pw.SizedBox(height: 5),
                    pw.Text(
                      '${_formatAmount(amount)} $currency',
                      style: pw.TextStyle(
                        fontSize: 28,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.green800,
                      ),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 15),

              _buildInfoRow('Mode de paiement', paymentMethod),
              if (description != null) _buildInfoRow('Description', description),

              pw.Spacer(),

              // Footer
              pw.Divider(color: PdfColors.grey300),
              pw.SizedBox(height: 10),
              pw.Center(
                child: pw.Column(
                  children: [
                    pw.Text(
                      'Merci d\'utiliser PayGuinee',
                      style: const pw.TextStyle(
                        fontSize: 12,
                        color: PdfColors.grey600,
                      ),
                    ),
                    pw.Text(
                      'www.payguinee.com | +224 XXX XXX XXX',
                      style: const pw.TextStyle(
                        fontSize: 10,
                        color: PdfColors.grey500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );

    return _savePdf(pdf, 'recu_$transactionId');
  }

  /// Generer un recu de transfert
  Future<File> generateTransferReceipt({
    required String transferId,
    required String senderName,
    required String recipientName,
    required String recipientPhone,
    required String recipientCountry,
    required double amountSent,
    required String currencySent,
    required double amountReceived,
    required String currencyReceived,
    required double fees,
    required double exchangeRate,
    required DateTime date,
    required String status,
    String? pickupCode,
  }) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a5,
        margin: const pw.EdgeInsets.all(20),
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Header
              pw.Center(
                child: pw.Column(
                  children: [
                    pw.Container(
                      width: 60,
                      height: 60,
                      decoration: pw.BoxDecoration(
                        color: PdfColors.blue,
                        borderRadius: pw.BorderRadius.circular(12),
                      ),
                      child: pw.Center(
                        child: pw.Text(
                          'PG',
                          style: pw.TextStyle(
                            color: PdfColors.white,
                            fontSize: 24,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    pw.SizedBox(height: 10),
                    pw.Text(
                      'PayGuinee',
                      style: pw.TextStyle(
                        fontSize: 24,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.blue800,
                      ),
                    ),
                    pw.Text(
                      'Recu de Transfert International',
                      style: const pw.TextStyle(
                        fontSize: 14,
                        color: PdfColors.grey700,
                      ),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 20),
              pw.Divider(color: PdfColors.grey300),
              pw.SizedBox(height: 15),

              _buildInfoRow('N° Transfert', transferId),
              _buildInfoRow('Date', DateFormat('dd/MM/yyyy HH:mm').format(date)),
              _buildInfoRow('Statut', status),

              if (pickupCode != null) ...[
                pw.SizedBox(height: 10),
                pw.Container(
                  width: double.infinity,
                  padding: const pw.EdgeInsets.all(10),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.amber50,
                    border: pw.Border.all(color: PdfColors.amber),
                    borderRadius: pw.BorderRadius.circular(8),
                  ),
                  child: pw.Column(
                    children: [
                      pw.Text(
                        'Code de retrait',
                        style: const pw.TextStyle(fontSize: 12),
                      ),
                      pw.Text(
                        pickupCode,
                        style: pw.TextStyle(
                          fontSize: 20,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.amber800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              pw.SizedBox(height: 15),
              pw.Divider(color: PdfColors.grey300),
              pw.SizedBox(height: 15),

              _buildInfoRow('Expediteur', senderName),
              _buildInfoRow('Destinataire', recipientName),
              _buildInfoRow('Telephone', recipientPhone),
              _buildInfoRow('Pays', recipientCountry),

              pw.SizedBox(height: 15),
              pw.Divider(color: PdfColors.grey300),
              pw.SizedBox(height: 15),

              _buildInfoRow('Montant envoye', '${amountSent.toStringAsFixed(2)} $currencySent'),
              _buildInfoRow('Frais', '${fees.toStringAsFixed(2)} $currencySent'),
              _buildInfoRow('Taux de change', '1 $currencySent = ${exchangeRate.toStringAsFixed(2)} $currencyReceived'),
              pw.SizedBox(height: 10),

              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(10),
                decoration: pw.BoxDecoration(
                  color: PdfColors.green50,
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: pw.Column(
                  children: [
                    pw.Text('Montant a recevoir'),
                    pw.Text(
                      '${_formatAmountDouble(amountReceived)} $currencyReceived',
                      style: pw.TextStyle(
                        fontSize: 22,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.green800,
                      ),
                    ),
                  ],
                ),
              ),

              pw.Spacer(),

              pw.Divider(color: PdfColors.grey300),
              pw.SizedBox(height: 10),
              pw.Center(
                child: pw.Text(
                  'www.payguinee.com',
                  style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey500),
                ),
              ),
            ],
          );
        },
      ),
    );

    return _savePdf(pdf, 'transfert_$transferId');
  }

  pw.Widget _buildInfoRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 3),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            label,
            style: const pw.TextStyle(color: PdfColors.grey700),
          ),
          pw.Text(
            value,
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
          ),
        ],
      ),
    );
  }

  String _formatAmount(int amount) {
    return amount.toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (match) => '${match.group(1)} ',
    );
  }

  String _formatAmountDouble(double amount) {
    return amount.toStringAsFixed(0).replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (match) => '${match.group(1)} ',
    );
  }

  Future<File> _savePdf(pw.Document pdf, String filename) async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/$filename.pdf');
    await file.writeAsBytes(await pdf.save());
    return file;
  }

  /// Partager un PDF
  Future<void> sharePdf(File file, {String? subject}) async {
    await Share.shareXFiles(
      [XFile(file.path)],
      subject: subject ?? 'Recu PayGuinee',
    );
  }
}
