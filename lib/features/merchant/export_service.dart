import 'dart:io';
import 'package:csv/csv.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:intl/intl.dart';
import 'package:excel/excel.dart';

/// Service d'export des transactions en CSV/Excel
class ExportService {
  static final ExportService _instance = ExportService._internal();
  factory ExportService() => _instance;
  ExportService._internal();

  /// Exporter les transactions en CSV
  Future<File> exportToCsv({
    required List<Map<String, dynamic>> transactions,
    String? filename,
  }) async {
    final List<List<dynamic>> rows = [
      // En-tetes
      ['Date', 'Heure', 'Reference', 'Type', 'Montant', 'Devise', 'Client', 'Telephone', 'Statut', 'Mode de paiement'],
    ];

    // Donnees
    for (final tx in transactions) {
      final date = DateTime.parse(tx['created_at'] ?? DateTime.now().toIso8601String());
      rows.add([
        DateFormat('dd/MM/yyyy').format(date),
        DateFormat('HH:mm').format(date),
        tx['reference'] ?? tx['id'] ?? '',
        tx['type'] ?? 'PAYMENT',
        tx['amount'] ?? 0,
        tx['currency'] ?? 'GNF',
        tx['customer_name'] ?? '',
        tx['customer_phone'] ?? '',
        tx['status'] ?? 'COMPLETED',
        tx['payment_method'] ?? '',
      ]);
    }

    final csv = const ListToCsvConverter().convert(rows);
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/${filename ?? 'transactions_${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}'}.csv');
    await file.writeAsString(csv);

    return file;
  }

  /// Exporter les transactions en Excel
  Future<File> exportToExcel({
    required List<Map<String, dynamic>> transactions,
    String? filename,
    String merchantName = 'PayGuinee',
  }) async {
    final excel = Excel.createExcel();
    final sheet = excel['Transactions'];

    // Titre
    sheet.cell(CellIndex.indexByString('A1')).value = TextCellValue('Rapport des Transactions - $merchantName');
    sheet.merge(CellIndex.indexByString('A1'), CellIndex.indexByString('J1'));

    // Date du rapport
    sheet.cell(CellIndex.indexByString('A2')).value = TextCellValue('Genere le: ${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now())}');
    sheet.merge(CellIndex.indexByString('A2'), CellIndex.indexByString('E2'));

    // Statistiques resumees
    final totalAmount = transactions.fold<int>(0, (sum, tx) => sum + (tx['amount'] as int? ?? 0));
    final completedCount = transactions.where((tx) => tx['status'] == 'COMPLETED').length;

    sheet.cell(CellIndex.indexByString('A4')).value = TextCellValue('Total transactions:');
    sheet.cell(CellIndex.indexByString('B4')).value = IntCellValue(transactions.length);
    sheet.cell(CellIndex.indexByString('C4')).value = TextCellValue('Completees:');
    sheet.cell(CellIndex.indexByString('D4')).value = IntCellValue(completedCount);
    sheet.cell(CellIndex.indexByString('E4')).value = TextCellValue('Montant total:');
    sheet.cell(CellIndex.indexByString('F4')).value = TextCellValue('$totalAmount GNF');

    // En-tetes du tableau
    final headers = ['Date', 'Heure', 'Reference', 'Type', 'Montant', 'Devise', 'Client', 'Telephone', 'Statut', 'Mode de paiement'];
    for (var i = 0; i < headers.length; i++) {
      final cell = sheet.cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 6));
      cell.value = TextCellValue(headers[i]);
      cell.cellStyle = CellStyle(
        bold: true,
        backgroundColorHex: ExcelColor.green,
        fontColorHex: ExcelColor.white,
      );
    }

    // Donnees
    for (var i = 0; i < transactions.length; i++) {
      final tx = transactions[i];
      final date = DateTime.parse(tx['created_at'] ?? DateTime.now().toIso8601String());
      final row = i + 7;

      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row)).value = TextCellValue(DateFormat('dd/MM/yyyy').format(date));
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row)).value = TextCellValue(DateFormat('HH:mm').format(date));
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 2, rowIndex: row)).value = TextCellValue(tx['reference'] ?? tx['id'] ?? '');
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 3, rowIndex: row)).value = TextCellValue(tx['type'] ?? 'PAYMENT');
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 4, rowIndex: row)).value = IntCellValue(tx['amount'] ?? 0);
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 5, rowIndex: row)).value = TextCellValue(tx['currency'] ?? 'GNF');
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 6, rowIndex: row)).value = TextCellValue(tx['customer_name'] ?? '');
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 7, rowIndex: row)).value = TextCellValue(tx['customer_phone'] ?? '');
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 8, rowIndex: row)).value = TextCellValue(tx['status'] ?? 'COMPLETED');
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 9, rowIndex: row)).value = TextCellValue(tx['payment_method'] ?? '');
    }

    // Ajuster la largeur des colonnes
    for (var i = 0; i < headers.length; i++) {
      sheet.setColumnWidth(i, 15);
    }

    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/${filename ?? 'transactions_${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}'}.xlsx');
    await file.writeAsBytes(excel.encode()!);

    return file;
  }

  /// Partager un fichier
  Future<void> shareFile(File file, {String? subject}) async {
    await Share.shareXFiles(
      [XFile(file.path)],
      subject: subject ?? 'Export PayGuinee',
    );
  }

  /// Exporter et partager en CSV
  Future<void> exportAndShareCsv(List<Map<String, dynamic>> transactions) async {
    final file = await exportToCsv(transactions: transactions);
    await shareFile(file, subject: 'Transactions PayGuinee (CSV)');
  }

  /// Exporter et partager en Excel
  Future<void> exportAndShareExcel(List<Map<String, dynamic>> transactions, {String? merchantName}) async {
    final file = await exportToExcel(transactions: transactions, merchantName: merchantName ?? 'PayGuinee');
    await shareFile(file, subject: 'Transactions PayGuinee (Excel)');
  }
}
