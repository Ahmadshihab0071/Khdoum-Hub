import 'package:barcode_widget/barcode_widget.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/colors.dart';
import '../../../core/theme/text_styles.dart';

/// Plain navy Code 128 barcode with the tracking ID underneath.
class ShipmentBarcodeDisplay extends StatelessWidget {
  const ShipmentBarcodeDisplay({
    super.key,
    required this.trackingId,
    this.height = 76,
  });

  final String trackingId;
  final double height;

  @override
  Widget build(BuildContext context) {
    final value = trackingId.trim();
    if (value.isEmpty) {
      return const SizedBox.shrink();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : 360.0;
        var barcodeWidth = maxWidth.clamp(160.0, 360.0);
        // Snap every bar to a whole number of screen pixels so all bars of the
        // same size are drawn equally wide; uneven bars make cameras misread.
        final modules = _moduleCount(value);
        if (modules > 0) {
          final dpr = MediaQuery.devicePixelRatioOf(context);
          final pxPerModule = (barcodeWidth * dpr / modules).floor();
          final snapped = modules * (pxPerModule < 1 ? 1 : pxPerModule) / dpr;
          if (snapped <= maxWidth) barcodeWidth = snapped;
        }

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            BarcodeWidget(
              barcode: Barcode.code128(),
              data: value,
              width: barcodeWidth,
              height: height,
              drawText: false,
              color: kDeepNavy,
              backgroundColor: Colors.transparent,
              errorBuilder: (context, error) => Text(
                value,
                style: AppTextStyles.strong(fontSize: 16),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              value.toUpperCase(),
              textAlign: TextAlign.center,
              style: AppTextStyles.eyebrow(fontSize: 13),
            ),
          ],
        );
      },
    );
  }

  /// Number of narrowest-bar units in the Code 128 symbol for [data].
  static int _moduleCount(String data) {
    try {
      final bars = Barcode.code128()
          .make(data, width: 1000, height: 10, drawText: false)
          .whereType<BarcodeBar>()
          .toList();
      if (bars.isEmpty) return 0;
      final unit = bars.map((b) => b.width).reduce((a, b) => a < b ? a : b);
      final total = bars.fold<double>(0, (sum, b) => sum + b.width);
      return unit > 0 ? (total / unit).round() : 0;
    } catch (_) {
      return 0;
    }
  }
}
