import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'app_alerts.dart';

/// [shelfLabel] prints a shelf barcode carrying the Hub ID: wider, and digits
/// packed in pairs (Code 128 C) so it stays scannable. [label] is the text
/// under it (defaults to [data]).
Future<void> printBarcodeLabel(
  BuildContext context,
  String data, {
  bool shelfLabel = false,
  String? label,
}) async {
  if (data.isEmpty) {
    return;
  }
  final barcodeWidth = shelfLabel ? 500.0 : 280.0;

  try {
    await Printing.layoutPdf(
      name: data,
      onLayout: (format) async {
        final doc = pw.Document();
        doc.addPage(
          pw.Page(
            pageFormat: PdfPageFormat(barcodeWidth + 40, 160),
            margin: const pw.EdgeInsets.all(16),
            build: (context) {
              return pw.Center(
                child: pw.Column(
                  mainAxisAlignment: pw.MainAxisAlignment.center,
                  children: [
                    pw.BarcodeWidget(
                      barcode: pw.Barcode.code128(
                        useCode128A: false,
                        useCode128B: true,
                        useCode128C: shelfLabel,
                      ),
                      data: data.trim(),
                      width: barcodeWidth,
                      height: 80,
                      drawText: false,
                    ),
                    pw.SizedBox(height: 10),
                    pw.Text(
                      label ?? data,
                      style: pw.TextStyle(
                        fontSize: 12,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
        return doc.save();
      },
    );
  } catch (_) {
    if (!context.mounted) {
      return;
    }
    await showErrorAlert(context, text: 'Unable to print barcode');
  }
}
