import 'package:barcode_widget/barcode_widget.dart';
import 'package:flutter/material.dart';

import '../../../core/widgets/custom_text.dart';

class ShelfBarcodeDisplay extends StatelessWidget {
  const ShelfBarcodeDisplay({super.key, required this.shelfId});

  final String shelfId;

  @override
  Widget build(BuildContext context) {
    if (shelfId.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        BarcodeWidget(
          barcode: Barcode.code128(),
          data: shelfId,
          width: 220,
          height: 48,
          drawText: false,
          backgroundColor: Colors.white,
          color: Colors.black,
        ),
        const SizedBox(height: 8),
        CustomText(
          text: shelfId,
          fontSize: 13,
          fontWeight: FontWeight.w700,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
