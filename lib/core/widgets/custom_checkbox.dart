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
    return Semantics(
      checked: value,
      child: GestureDetector(
        onTap: onTap,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: value ? kDeepNavy : Colors.white,
                borderRadius: BorderRadius.circular(7),
                border: Border.all(color: kDeepNavy, width: 2),
              ),
              child: value
                  ? const Icon(Icons.check_rounded, color: kSacredOrange, size: 18)
                  : null,
            ),
            if (label != null) ...[
              const SizedBox(width: 12),
              CustomText(
                text: label!,
                fontSize: fontSize ?? 17,
                fontWeight: fontWeight ?? FontWeight.w700,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
