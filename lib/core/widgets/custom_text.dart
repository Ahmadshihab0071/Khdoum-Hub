import 'package:flutter/material.dart';

import '../theme/text_styles.dart';

class CustomText extends StatelessWidget {
  final String text;
  final double? fontSize;
  final double? height;
  final double? wordSpacing;
  final FontWeight? fontWeight;
  final Color? color;
  final TextAlign? textAlign;
  final TextOverflow? overflow;
  final int? maxLines;

  const CustomText({
    super.key,
    required this.text,
    this.fontSize,
    this.fontWeight,
    this.color,
    this.textAlign,
    this.wordSpacing,
    this.height,
    this.overflow,
    this.maxLines,
  });

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textAlign: textAlign,
      overflow: overflow,
      maxLines: maxLines,
      style: AppTextStyles.label(
        fontSize: fontSize ?? 15,
        fontWeight: fontWeight ?? FontWeight.w400,
      ).copyWith(
        color: color,
        height: height,
        wordSpacing: wordSpacing,
      ),
    );
  }
}
