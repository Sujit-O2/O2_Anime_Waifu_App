import 'dart:io';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/foundation.dart';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:excel/excel.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'budget_coach_service.dart';

/// 📂 Statement Import Service
///
/// Handles picking and parsing bank statements (CSV, Excel, PDF) to import transaction history.
class StatementImportService {
  StatementImportService._();
  static final StatementImportService instance = StatementImportService._();

  /// Pick a file and parse it into Transactions
  Future<List<Transaction>> importStatement() async {
    try {
      final PlatformFile? picked = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['csv', 'txt', 'xls', 'xlsx', 'pdf'],
      );

      final filePath = picked?.path;
      if (picked == null || filePath == null) return [];

      final file = File(filePath);
      final extension = picked.extension?.toLowerCase();

      if (extension == 'pdf') {
        return await _parsePdf(file);
      } else if (extension == 'xls' || extension == 'xlsx') {
        return await _parseExcel(file);
      } else {
        final lines = await file.readAsLines();
        return _parseCsv(lines);
      }
    } catch (e) {
      AppLogger.debug('Auto', 'Error importing statement: $e');
      return [];
    }
  }

  Future<List<Transaction>> _parsePdf(File file) async {
    final List<Transaction> transactions = [];
    try {
      final Uint8List bytes = await file.readAsBytes();
      final PdfDocument document = PdfDocument(inputBytes: bytes);
      final String text = PdfTextExtractor(document).extractText();
      document.dispose();

      // Banks usually have tables in PDFs. Extraction can be messy.
      // We'll look for lines that contain a date and an amount.
      final lines = text.split('\n');
      for (var line in lines) {
        final tx = _parseLine(line);
        if (tx != null) transactions.add(tx);
      }
    } catch (e) {
      AppLogger.debug('Auto', 'PDF Parse Error: $e');
    }
    return transactions;
  }

  Future<List<Transaction>> _parseExcel(File file) async {
    final List<Transaction> transactions = [];
    try {
      final bytes = await file.readAsBytes();
      final excel = Excel.decodeBytes(bytes);

      for (var table in excel.tables.keys) {
        final currentTable = excel.tables[table];
        if (currentTable == null) continue;
        for (var row in currentTable.rows) {
          // Convert row to a simple string for our existing line parser
          final line = row
              .map((cell) => cell?.value?.toString() ?? '')
              .join(' ');
          final tx = _parseLine(line);
          if (tx != null) transactions.add(tx);
        }
      }
    } catch (e) {
      AppLogger.debug('Auto', 'Excel Parse Error: $e');
    }
    return transactions;
  }

  Transaction? _parseLine(String line) {
    if (line.length < 10) return null;

    final date = _tryParseDate(line);
    if (date == null) return null;

    // Look for amount (Rs. 100 or 100.00)
    final amountMatch = RegExp(
      r'(?:Rs\.?|INR)?\s*([\d,]+\.\d{2})',
      caseSensitive: false,
    ).firstMatch(line);
    if (amountMatch == null) return null;

    final groupVal = amountMatch.group(1);
    if (groupVal == null) return null;
    final amount = double.tryParse(groupVal.replaceAll(',', ''));
    if (amount == null || amount <= 0) return null;

    // Guess if it's a debit or credit
    TransactionType type = TransactionType.expense;
    if (line.toLowerCase().contains('cr') ||
        line.toLowerCase().contains('credit')) {
      type = TransactionType.income;
    }

    // Try to extract some description
    final description = _extractDescription(line);

    return Transaction(
      id: 'imp_${date.millisecondsSinceEpoch}_${amount.toInt()}',
      description: description,
      amount: amount,
      category: _guessCategory(description),
      date: date,
      type: type,
      notes: 'Imported from file: "$line"',
      createdAt: DateTime.now(),
    );
  }

  String _extractDescription(String line) {
    // Basic heuristic: find words longer than 3 chars that aren't dates or amounts
    final parts = line.split(RegExp(r'\s+'));
    final descParts = parts
        .where((p) => p.length > 3 && !RegExp(r'\d').hasMatch(p))
        .toList();

    return descParts.isNotEmpty ? descParts.join(' ') : 'Imported Transaction';
  }

  List<Transaction> _parseCsv(List<String> lines) {
    final List<Transaction> transactions = [];
    for (var line in lines) {
      final tx = _parseLine(_smartCsvReplace(line));
      if (tx != null) transactions.add(tx);
    }
    return transactions;
  }

  String _smartCsvReplace(String line) {
    final result = StringBuffer();
    bool inQuotes = false;
    for (int i = 0; i < line.length; i++) {
      final c = line[i];
      if (c == '"') {
        inQuotes = !inQuotes;
      } else if (c == ',' && !inQuotes) {
        result.write(' ');
      } else {
        result.write(c);
      }
    }
    return result.toString();
  }

  DateTime? _tryParseDate(String input) {
    // Match ISO 8601 YYYY-MM-DD (with optional time)
    final iso = RegExp(r'(\d{4})-(\d{1,2})-(\d{1,2})').firstMatch(input);
    if (iso != null) {
      final year = int.tryParse(iso.group(1) ?? '');
      final month = int.tryParse(iso.group(2) ?? '');
      final day = int.tryParse(iso.group(3) ?? '');
      if (year != null && month != null && day != null) {
        return DateTime(year, month, day);
      }
    }
    // Matches DD-MM-YYYY or DD/MM/YYYY
    final dmy = RegExp(
      r'(\d{1,2})[/-](\d{1,2})[/-](\d{2,4})',
    ).firstMatch(input);
    if (dmy != null) {
      int? day = int.tryParse(dmy.group(1) ?? '');
      int? month = int.tryParse(dmy.group(2) ?? '');
      int? year = int.tryParse(dmy.group(3) ?? '');
      if (day != null && month != null && year != null) {
        if (year < 100) year += 2000;
        return DateTime(year, month, day);
      }
    }
    return null;
  }

  String _guessCategory(String description) {
    final desc = description.toLowerCase();
    if (desc.contains('amazon') || desc.contains('flipkart')) return 'Shopping';
    if (desc.contains('zomato') ||
        desc.contains('swiggy') ||
        desc.contains('restau'))
      return 'Food';
    if (desc.contains('uber') || desc.contains('ola') || desc.contains('fuel'))
      return 'Transport';
    if (desc.contains('rent') || desc.contains('bill')) return 'Bills';
    return 'General';
  }
}
