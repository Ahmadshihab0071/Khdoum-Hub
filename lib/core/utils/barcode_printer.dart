import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'app_alerts.dart';

Future<void> printBarcodeLabel(BuildContext context, String data) async {
  if (data.isEmpty) {
    return;
  }

  try {
    await Printing.layoutPdf(
      name: data,
      onLayout: (format) async {
        final doc = pw.Document();
        doc.addPage(
          pw.Page(
            pageFormat: const PdfPageFormat(320, 160),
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
                        useCode128C: false,
                      ),
                      data: data.trim(),
                      width: 280,
                      height: 80,
                      drawText: false,
                    ),
                    pw.SizedBox(height: 10),
                    pw.Text(
                      data,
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
