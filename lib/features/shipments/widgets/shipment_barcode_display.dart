import 'package:barcode_widget/barcode_widget.dart';
import 'package:flutter/material.dart';

import '../../../core/widgets/custom_text.dart';

class ShipmentBarcodeDisplay extends StatelessWidget {
  const ShipmentBarcodeDisplay({super.key, required this.trackingId});

  final String trackingId;

  @override
  Widget build(BuildContext context) {
    if (trackingId.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        BarcodeWidget(
          barcode: Barcode.code128(),
          data: trackingId,
          width: 220,
          height: 48,
          drawText: false,
          backgroundColor: Colors.white,
          color: Colors.black,
        ),
        const SizedBox(height: 8),
        CustomText(
          text: trackingId,
          fontSize: 13,
          fontWeight: FontWeight.w700,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
