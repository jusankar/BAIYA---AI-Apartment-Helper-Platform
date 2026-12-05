import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class PdfReportRow {
  final String code;
  final String partyOrDoor;
  final String description;
  final String date;
  final String amountText;

  const PdfReportRow({
    required this.code,
    required this.partyOrDoor,
    required this.description,
    required this.date,
    required this.amountText,
  });
}

class PdfReportSummaryItem {
  final String label;
  final String value;

  const PdfReportSummaryItem({
    required this.label,
    required this.value,
  });
}

/// Pure-Dart PDF 1.4 Generator & Downloader Service for Monthly Earnings,
/// Owner Expenses, and Admin Consolidated Reports.
class PdfReportService {
  static const int maxReportDescriptionLength = 45;

  /// Enforces a strict character limit on work descriptions in reports.
  static String limitWorkDescription(
    String rawText, {
    int maxLength = maxReportDescriptionLength,
  }) {
    final singleLine = rawText.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (singleLine.isEmpty) return 'Service request';
    if (singleLine.length <= maxLength) return singleLine;
    return '${singleLine.substring(0, maxLength)}...';
  }

  /// Generates a standard PDF 1.4 file, saves it to the device Downloads folder
  /// (with fallback to system temp directory), and presents a download summary
  /// & preview dialog.
  static Future<void> generateAndDownloadPdf({
    required BuildContext context,
    required String fileNamePrefix,
    required String reportTitle,
    required String subtitle,
    required String filterSummary,
    required List<PdfReportSummaryItem> summaryItems,
    required List<PdfReportRow> rows,
  }) async {
    final now = DateTime.now();
    final timestampStr = DateFormat('dd MMM yyyy, hh:mm a').format(now);
    final fileStamp = DateFormat('yyyyMMdd_HHmmss').format(now);
    final safePrefix =
        fileNamePrefix.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final fileName = '${safePrefix}_$fileStamp.pdf';

    final pdfBytes = _buildPdf14DocumentBytes(
      reportTitle: reportTitle,
      subtitle: subtitle,
      filterSummary: filterSummary,
      generatedAt: timestampStr,
      summaryItems: summaryItems,
      rows: rows,
    );

    String savedPath = '';
    try {
      final downloadDirs = [
        Directory('/storage/emulated/0/Download'),
        Directory('/sdcard/Download'),
      ];
      File? targetFile;
      for (final dir in downloadDirs) {
        if (await dir.exists()) {
          final candidate = File('${dir.path}/$fileName');
          try {
            await candidate.writeAsBytes(pdfBytes, flush: true);
            targetFile = candidate;
            break;
          } catch (_) {
            // Fallback if scoped storage blocks direct write
          }
        }
      }

      if (targetFile == null) {
        final fallbackDir = Directory.systemTemp;
        targetFile = File('${fallbackDir.path}/$fileName');
        await targetFile.writeAsBytes(pdfBytes, flush: true);
      }
      savedPath = targetFile.path;
    } catch (e) {
      savedPath = 'In-Memory PDF ($fileName)';
    }

    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('PDF Downloaded: $fileName'),
        backgroundColor: const Color(0xFF16A34A),
        duration: const Duration(seconds: 3),
      ),
    );

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          insetPadding: const EdgeInsets.all(16),
          child: Container(
            padding: const EdgeInsets.all(18),
            constraints: const BoxConstraints(maxHeight: 600),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEE2E2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.picture_as_pdf_rounded,
                        color: Color(0xFFDC2626),
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            reportTitle,
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          Text(
                            'Saved PDF (${(pdfBytes.length / 1024).toStringAsFixed(1)} KB)',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF16A34A),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'File Location: $savedPath',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF334155),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '$subtitle · $filterSummary',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: summaryItems.map((item) {
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0FDF4),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFBBF7D0)),
                      ),
                      child: Text(
                        '${item.label}: ${item.value}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF166534),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                const Text(
                  'PDF Table Preview (Work description limited to 45 chars):',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 8),
                Flexible(
                  child: Container(
                    decoration: BoxDecoration(
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: rows.isEmpty
                        ? const Padding(
                            padding: EdgeInsets.all(20),
                            child: Center(
                              child: Text(
                                'No rows in selected filter.',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                            ),
                          )
                        : ListView.separated(
                            shrinkWrap: true,
                            itemCount: rows.length,
                            separatorBuilder: (_, __) => const Divider(
                              height: 1,
                              color: Color(0xFFE2E8F0),
                            ),
                            itemBuilder: (context, idx) {
                              final r = rows[idx];
                              final limitedDesc = limitWorkDescription(
                                r.description,
                                maxLength: maxReportDescriptionLength,
                              );
                              return Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 8,
                                ),
                                child: Row(
                                  children: [
                                    SizedBox(
                                      width: 68,
                                      child: Text(
                                        r.code,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF475569),
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            r.partyOrDoor,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                              color: Color(0xFF0F172A),
                                            ),
                                          ),
                                          Text(
                                            limitedDesc,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 11.5,
                                              color: Color(0xFF475569),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      r.amountText,
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w900,
                                        color: Color(0xFF0F172A),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0F172A),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: () => Navigator.of(ctx).pop(),
                    icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
                    label: const Text(
                      'Done',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Sanitizes text for standard PDF Type1 Helvetica encoding and enforces length limits.
  static String _pdfSafeText(String input, {int maxLen = 45}) {
    final normalized = input
        .replaceAll('₹', 'Rs.')
        .replaceAll('·', '-')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    final asciiBuffer = StringBuffer();
    for (final codeUnit in normalized.codeUnits) {
      if (codeUnit >= 32 && codeUnit <= 126) {
        asciiBuffer.writeCharCode(codeUnit);
      }
    }
    var clean = asciiBuffer.toString().trim();
    if (clean.isEmpty) {
      clean = 'Native voice/script request';
    }
    if (clean.length > maxLen) {
      clean = '${clean.substring(0, maxLen)}...';
    }
    return clean
        .replaceAll(r'\', r'\\')
        .replaceAll('(', r'\(')
        .replaceAll(')', r'\)');
  }

  /// Builds a valid Adobe PDF 1.4 binary file containing the formatted report.
  static List<int> _buildPdf14DocumentBytes({
    required String reportTitle,
    required String subtitle,
    required String filterSummary,
    required String generatedAt,
    required List<PdfReportSummaryItem> summaryItems,
    required List<PdfReportRow> rows,
  }) {
    final stream = StringBuffer();

    // Header Banner
    stream.writeln('0.06 0.09 0.16 rg');
    stream.writeln('36 742 540 58 re f');

    stream.writeln('BT');
    stream.writeln('/F2 15 Tf');
    stream.writeln('1 1 1 rg');
    stream.writeln('48 776 Td');
    stream.writeln('(${_pdfSafeText(reportTitle, maxLen: 60)}) Tj');
    stream.writeln('ET');

    stream.writeln('BT');
    stream.writeln('/F1 10 Tf');
    stream.writeln('0.85 0.90 0.96 rg');
    stream.writeln('48 756 Td');
    stream.writeln(
      '(${_pdfSafeText('$subtitle | $filterSummary | Generated: $generatedAt', maxLen: 85)}) Tj',
    );
    stream.writeln('ET');

    // Summary Section Box
    stream.writeln('0.96 0.98 0.99 rg');
    stream.writeln('36 680 540 50 re f');
    stream.writeln('0.82 0.86 0.90 RG');
    stream.writeln('1 w');
    stream.writeln('36 680 540 50 re S');

    final summaryLine = summaryItems
        .map((s) => '${s.label}: ${s.value}')
        .join('   |   ');

    stream.writeln('BT');
    stream.writeln('/F2 11 Tf');
    stream.writeln('0.06 0.09 0.16 rg');
    stream.writeln('48 708 Td');
    stream.writeln('(MONTHLY SUMMARY TOTALS) Tj');
    stream.writeln('ET');

    stream.writeln('BT');
    stream.writeln('/F2 10.5 Tf');
    stream.writeln('0.09 0.40 0.20 rg');
    stream.writeln('48 691 Td');
    stream.writeln('(${_pdfSafeText(summaryLine, maxLen: 90)}) Tj');
    stream.writeln('ET');

    // Table Header Bar
    stream.writeln('0.15 0.20 0.30 rg');
    stream.writeln('36 646 540 22 re f');

    stream.writeln('BT');
    stream.writeln('/F2 9.5 Tf');
    stream.writeln('1 1 1 rg');
    stream.writeln('42 653 Td');
    stream.writeln('(ID / CODE) Tj');
    stream.writeln('75 0 Td');
    stream.writeln('(PARTY / DOOR) Tj');
    stream.writeln('115 0 Td');
    stream.writeln('(WORK DESCRIPTION [MAX 45 CHARS]) Tj');
    stream.writeln('195 0 Td');
    stream.writeln('(DATE) Tj');
    stream.writeln('65 0 Td');
    stream.writeln('(AMOUNT) Tj');
    stream.writeln('ET');

    var y = 628;
    final maxRowsOnPage = rows.length > 26 ? 26 : rows.length;

    if (maxRowsOnPage == 0) {
      stream.writeln('BT');
      stream.writeln('/F1 10 Tf');
      stream.writeln('0.35 0.40 0.48 rg');
      stream.writeln('48 620 Td');
      stream.writeln('(No completed records found for the selected filter.) Tj');
      stream.writeln('ET');
    } else {
      for (var i = 0; i < maxRowsOnPage; i++) {
        final r = rows[i];
        if (i.isEven) {
          stream.writeln('0.98 0.99 1.0 rg');
          stream.writeln('36 ${y - 5} 540 18 re f');
        }

        final safeCode = _pdfSafeText(r.code, maxLen: 12);
        final safeParty = _pdfSafeText(r.partyOrDoor, maxLen: 20);
        final safeDesc = _pdfSafeText(
          limitWorkDescription(r.description, maxLength: 42),
          maxLen: 42,
        );
        final safeDate = _pdfSafeText(r.date, maxLen: 12);
        final safeAmt = _pdfSafeText(r.amountText, maxLen: 12);

        stream.writeln('BT');
        stream.writeln('/F1 8.8 Tf');
        stream.writeln('0.10 0.14 0.20 rg');
        stream.writeln('42 $y Td');
        stream.writeln('($safeCode) Tj');
        stream.writeln('75 0 Td');
        stream.writeln('($safeParty) Tj');
        stream.writeln('115 0 Td');
        stream.writeln('($safeDesc) Tj');
        stream.writeln('195 0 Td');
        stream.writeln('($safeDate) Tj');
        stream.writeln('65 0 Td');
        stream.writeln('($safeAmt) Tj');
        stream.writeln('ET');

        y -= 20;
      }
    }

    // Footer
    stream.writeln('BT');
    stream.writeln('/F1 8.5 Tf');
    stream.writeln('0.45 0.50 0.58 rg');
    stream.writeln('36 32 Td');
    stream.writeln(
      '(BAIYA AI Apartment Helper Platform - Official Firestore Financial Settlement & Billing Statement) Tj',
    );
    stream.writeln('ET');

    final contentStr = stream.toString();
    final contentBytes = ascii.encode(contentStr);

    final objects = <String>[
      '1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n',
      '2 0 obj\n<< /Type /Pages /Kids [3 0 R] /Count 1 >>\nendobj\n',
      '3 0 obj\n<< /Type /Page /Parent 2 0 R /MediaBox [0 0 612 842] /Resources << /Font << /F1 4 0 R /F2 5 0 R >> >> /Contents 6 0 R >>\nendobj\n',
      '4 0 obj\n<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>\nendobj\n',
      '5 0 obj\n<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold >>\nendobj\n',
      '6 0 obj\n<< /Length ${contentBytes.length} >>\nstream\n$contentStr\nendstream\nendobj\n',
    ];

    final pdfBuffer = StringBuffer('%PDF-1.4\n');
    final offsets = <int>[];

    for (final obj in objects) {
      offsets.add(pdfBuffer.length);
      pdfBuffer.write(obj);
    }

    final xrefOffset = pdfBuffer.length;
    pdfBuffer.writeln('xref');
    pdfBuffer.writeln('0 ${objects.length + 1}');
    pdfBuffer.writeln('0000000000 65535 f ');
    for (final offset in offsets) {
      pdfBuffer.writeln('${offset.toString().padLeft(10, '0')} 00000 n ');
    }
    pdfBuffer.writeln('trailer');
    pdfBuffer.writeln('<< /Size ${objects.length + 1} /Root 1 0 R >>');
    pdfBuffer.writeln('startxref');
    pdfBuffer.writeln('$xrefOffset');
    pdfBuffer.write('%%EOF');

    return ascii.encode(pdfBuffer.toString());
  }
}
