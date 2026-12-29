import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../models/org_profile_model.dart';
import '../../models/payslip_model.dart';

class PayslipPdfService {
  const PayslipPdfService._();

  static String _pdfCurrencyPrefix(PayslipModel payslip, OrgProfileModel org) {
    final code = payslip.currency.isNotEmpty ? payslip.currency : org.currency;
    if (code.toUpperCase() == 'USD') return '\$';
    return '${code.toUpperCase()} ';
  }

  static String _fmt(double amount, String prefix) {
    return '$prefix${NumberFormat('#,##0.00').format(amount)}';
  }

  static String buildFileName(PayslipModel payslip) {
    final rawName = [
      'Payslip',
      if (payslip.employeeName.isNotEmpty) payslip.employeeName,
      if (payslip.displayPeriod.isNotEmpty) payslip.displayPeriod,
    ].join('_');
    final sanitized = rawName.replaceAll(RegExp(r'[^a-zA-Z0-9_-]+'), '_');
    return '$sanitized.pdf';
  }

  static Future<Uint8List> buildPayslipPdf({
    required PayslipModel payslip,
    required OrgProfileModel orgProfile,
    Map<String, dynamic> settings = const {},
  }) async {
    final doc = pw.Document(
      title: 'Payslip ${payslip.displayPeriod}',
      author: orgProfile.name,
    );

    final prefix = _pdfCurrencyPrefix(payslip, orgProfile);
    const navy = PdfColor.fromInt(0xFF0F172A);
    const indigo = PdfColor.fromInt(0xFF3B49DF);
    const slate = PdfColor.fromInt(0xFF475569);
    const border = PdfColor.fromInt(0xFFE2E8F0);
    const surface = PdfColor.fromInt(0xFFF8FAFC);
    const emerald = PdfColor.fromInt(0xFF047857);

    // Build earnings rows from real server data only
    final earningRows = <(String, double)>[];
    if (payslip.earningsItems.isNotEmpty) {
      for (final item in payslip.earningsItems) {
        final label = (item['label'] ?? item['name'] ?? item['title'] ?? 'Earning').toString();
        final amt = double.tryParse((item['amount'] ?? item['value'] ?? '0').toString()) ?? 0;
        earningRows.add((label, amt));
      }
    } else {
      if (payslip.basicSalary > 0) earningRows.add(('Basic Salary', payslip.basicSalary));
      if (payslip.hra > 0) earningRows.add(('HRA', payslip.hra));
      if (payslip.allowances > 0) earningRows.add(('Allowances', payslip.allowances));
      if (payslip.bonus > 0) earningRows.add(('Bonus / Incentives', payslip.bonus));
      if (earningRows.isEmpty) {
        earningRows.add(('Gross Earnings', payslip.grossPay));
      }
    }

    // Build deductions rows from real server data only
    final deductionRows = <(String, double)>[];
    if (payslip.deductionItems.isNotEmpty) {
      for (final item in payslip.deductionItems) {
        final label = (item['label'] ?? item['name'] ?? item['title'] ?? 'Deduction').toString();
        final amt = double.tryParse((item['amount'] ?? item['value'] ?? '0').toString()) ?? 0;
        deductionRows.add((label, amt));
      }
    } else {
      if (payslip.tax > 0) deductionRows.add(('Income Tax / TDS', payslip.tax));
      if (payslip.pf > 0) deductionRows.add(('Provident Fund', payslip.pf));
      if (deductionRows.isEmpty) {
        deductionRows.add(('Total Deductions', payslip.deductions));
      }
    }

    final footerNote = (settings['footerNote'] ??
            settings['disclaimer'] ??
            'This is a computer-generated payslip from ${orgProfile.name} and does not require a physical signature.')
        .toString();

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              // Header Banner
              pw.Container(
                padding: const pw.EdgeInsets.all(20),
                decoration: pw.BoxDecoration(
                  color: navy,
                  borderRadius: pw.BorderRadius.circular(10),
                ),
                child: pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Expanded(
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            orgProfile.name,
                            style: pw.TextStyle(
                              color: PdfColors.white,
                              fontSize: 18,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                          if (orgProfile.address.isNotEmpty) ...[
                            pw.SizedBox(height: 4),
                            pw.Text(
                              orgProfile.address,
                              style: const pw.TextStyle(
                                color: PdfColors.grey300,
                                fontSize: 9.5,
                              ),
                            ),
                          ],
                          if (orgProfile.email.isNotEmpty ||
                              orgProfile.website.isNotEmpty) ...[
                            pw.SizedBox(height: 2),
                            pw.Text(
                              [
                                if (orgProfile.email.isNotEmpty)
                                  orgProfile.email,
                                if (orgProfile.website.isNotEmpty)
                                  orgProfile.website,
                              ].join('  |  '),
                              style: const pw.TextStyle(
                                color: PdfColors.grey400,
                                fontSize: 9,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        pw.Text(
                          'PAYSLIP',
                          style: pw.TextStyle(
                            color: PdfColors.white,
                            fontSize: 16,
                            fontWeight: pw.FontWeight.bold,
                            letterSpacing: 1.5,
                          ),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Container(
                          padding: const pw.EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: pw.BoxDecoration(
                            color: indigo,
                            borderRadius: pw.BorderRadius.circular(12),
                          ),
                          child: pw.Text(
                            payslip.displayPeriod.isNotEmpty
                                ? payslip.displayPeriod
                                : 'Statement',
                            style: pw.TextStyle(
                              color: PdfColors.white,
                              fontSize: 10,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 20),

              // Employee Details Box
              pw.Container(
                padding: const pw.EdgeInsets.all(14),
                decoration: pw.BoxDecoration(
                  color: surface,
                  borderRadius: pw.BorderRadius.circular(8),
                  border: pw.Border.all(color: border),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'EMPLOYEE DETAILS',
                      style: pw.TextStyle(
                        fontSize: 9.5,
                        fontWeight: pw.FontWeight.bold,
                        color: slate,
                        letterSpacing: 0.8,
                      ),
                    ),
                    pw.SizedBox(height: 10),
                    pw.Row(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Expanded(
                          child: pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: [
                              _metaLine('Employee Name', payslip.employeeName),
                              _metaLine('Employee Code', payslip.employeeCode),
                              _metaLine('Department', payslip.department),
                              _metaLine('Designation', payslip.designation),
                            ],
                          ),
                        ),
                        pw.SizedBox(width: 16),
                        pw.Expanded(
                          child: pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: [
                              _metaLine('Pay Period', payslip.displayPeriod),
                              _metaLine('Paid Date', payslip.paidDate),
                              _metaLine('Status', payslip.status),
                              _metaLine('Payment Mode', payslip.paymentMethod),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 20),

              // Earnings & Deductions Breakdown
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Expanded(
                    child: _breakdownBox(
                      title: 'EARNINGS',
                      rows: earningRows,
                      totalLabel: 'Gross Pay',
                      totalValue: payslip.grossPay,
                      prefix: prefix,
                      headerColor: indigo,
                      border: border,
                    ),
                  ),
                  pw.SizedBox(width: 14),
                  pw.Expanded(
                    child: _breakdownBox(
                      title: 'DEDUCTIONS',
                      rows: deductionRows,
                      totalLabel: 'Total Deductions',
                      totalValue: payslip.deductions,
                      prefix: prefix,
                      headerColor: slate,
                      border: border,
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 20),

              // Net Pay Highlight Banner
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 16,
                ),
                decoration: pw.BoxDecoration(
                  color: const PdfColor.fromInt(0xFFECFDF5),
                  borderRadius: pw.BorderRadius.circular(10),
                  border: pw.Border.all(
                    color: const PdfColor.fromInt(0xFFA7F3D0),
                  ),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'NET PAYABLE AMOUNT',
                          style: pw.TextStyle(
                            fontSize: 10,
                            fontWeight: pw.FontWeight.bold,
                            color: emerald,
                            letterSpacing: 0.6,
                          ),
                        ),
                        pw.SizedBox(height: 2),
                        pw.Text(
                          'Gross Pay minus Total Deductions',
                          style: const pw.TextStyle(
                            fontSize: 9,
                            color: slate,
                          ),
                        ),
                      ],
                    ),
                    pw.Text(
                      _fmt(payslip.netPay, prefix),
                      style: pw.TextStyle(
                        fontSize: 20,
                        fontWeight: pw.FontWeight.bold,
                        color: emerald,
                      ),
                    ),
                  ],
                ),
              ),
              pw.Spacer(),
              pw.Divider(color: border),
              pw.SizedBox(height: 6),
              pw.Text(
                footerNote,
                style: const pw.TextStyle(fontSize: 8.5, color: slate),
              ),
              pw.SizedBox(height: 4),
              pw.Text(
                'Generated on ${DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now())}',
                style: const pw.TextStyle(
                  fontSize: 8,
                  color: PdfColors.grey600,
                ),
              ),
            ],
          );
        },
      ),
    );

    return doc.save();
  }

  static pw.Widget _metaLine(String label, String value) {
    if (value.trim().isEmpty) return pw.SizedBox();
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 5),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 92,
            child: pw.Text(
              label,
              style: const pw.TextStyle(
                fontSize: 9.5,
                color: PdfColor.fromInt(0xFF64748B),
              ),
            ),
          ),
          pw.Expanded(
            child: pw.Text(
              value,
              style: pw.TextStyle(
                fontSize: 9.5,
                fontWeight: pw.FontWeight.bold,
                color: const PdfColor.fromInt(0xFF0F172A),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _breakdownBox({
    required String title,
    required List<(String, double)> rows,
    required String totalLabel,
    required double totalValue,
    required String prefix,
    required PdfColor headerColor,
    required PdfColor border,
  }) {
    return pw.Container(
      decoration: pw.BoxDecoration(
        borderRadius: pw.BorderRadius.circular(8),
        border: pw.Border.all(color: border),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: pw.BoxDecoration(
              color: headerColor,
              borderRadius: const pw.BorderRadius.vertical(
                top: pw.Radius.circular(7),
              ),
            ),
            child: pw.Text(
              title,
              style: pw.TextStyle(
                color: PdfColors.white,
                fontSize: 9.5,
                fontWeight: pw.FontWeight.bold,
                letterSpacing: 0.6,
              ),
            ),
          ),
          pw.Padding(
            padding: const pw.EdgeInsets.all(12),
            child: pw.Column(
              children: [
                ...rows.map(
                  (r) => pw.Padding(
                    padding: const pw.EdgeInsets.only(bottom: 6),
                    child: pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Expanded(
                          child: pw.Text(
                            r.$1,
                            style: const pw.TextStyle(fontSize: 9.5),
                          ),
                        ),
                        pw.Text(
                          _fmt(r.$2, prefix),
                          style: const pw.TextStyle(fontSize: 9.5),
                        ),
                      ],
                    ),
                  ),
                ),
                pw.Divider(color: border),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      totalLabel,
                      style: pw.TextStyle(
                        fontSize: 10,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.Text(
                      _fmt(totalValue, prefix),
                      style: pw.TextStyle(
                        fontSize: 10,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Opens native Share / Save-to-Files / Download sheet with the generated PDF.
  static Future<void> downloadOrSharePayslip({
    required PayslipModel payslip,
    required OrgProfileModel orgProfile,
    Map<String, dynamic> settings = const {},
  }) async {
    final bytes = await buildPayslipPdf(
      payslip: payslip,
      orgProfile: orgProfile,
      settings: settings,
    );
    await Printing.sharePdf(
      bytes: bytes,
      filename: buildFileName(payslip),
    );
  }

  /// Opens native OS Print / Save-as-PDF preview dialog.
  static Future<void> previewOrPrintPayslip({
    required PayslipModel payslip,
    required OrgProfileModel orgProfile,
    Map<String, dynamic> settings = const {},
  }) async {
    final bytes = await buildPayslipPdf(
      payslip: payslip,
      orgProfile: orgProfile,
      settings: settings,
    );
    await Printing.layoutPdf(
      name: buildFileName(payslip),
      onLayout: (_) async => bytes,
    );
  }
}
