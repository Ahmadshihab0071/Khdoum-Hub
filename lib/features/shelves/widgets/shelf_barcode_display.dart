import 'package:barcode_widget/barcode_widget.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/colors.dart';
import '../../../core/theme/text_styles.dart';

class ShelfBarcodeDisplay extends StatelessWidget {
  const ShelfBarcodeDisplay({super.key, required this.shelfId, this.caption});

  final String shelfId;

  /// Text under the bars (defaults to the encoded [shelfId]).
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final data = shelfId.trim();
    if (data.isEmpty) {
      return const SizedBox.shrink();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : 320.0;
        final barcodeWidth = maxWidth.clamp(160.0, 360.0);

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            BarcodeWidget(
              barcode: Barcode.code128(
                useCode128A: false,
                useCode128B: true,
                useCode128C: false,
              ),
              data: data,
              width: barcodeWidth,
              height: 70,
              drawText: false,
              backgroundColor: Colors.transparent,
              color: kDeepNavy,
            ),
            const SizedBox(height: 8),
            Text(
              (caption ?? data).toUpperCase(),
              textAlign: TextAlign.center,
              style: AppTextStyles.eyebrow(fontSize: 13),
            ),
          ],
        );
      },
    );
  }
}
