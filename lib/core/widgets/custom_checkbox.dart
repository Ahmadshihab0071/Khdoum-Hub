import 'package:flutter/material.dart';

import '../theme/colors.dart';
import 'custom_text.dart';

class CustomCheckbox extends StatelessWidget {
  final bool value;
  final String? label;
  final VoidCallback? onTap;
  final double? fontSize;
  final FontWeight? fontWeight;

  const CustomCheckbox({
    super.key,
    required this.value,
    this.label,
    this.onTap,
    this.fontSize,
    this.fontWeight,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(5),
              border: Border.all(color: kRed),
            ),
            child: Center(
              child: Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: value ? Colors.black.withValues(alpha: 0.8) : Colors.transparent,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
          ),
          if (label != null) ...[
            const SizedBox(width: 12),
            CustomText(
              text: label!,
              fontSize: fontSize ?? 12,
              fontWeight: fontWeight,
            ),
          ],
        ],
      ),
    );
  }
}
