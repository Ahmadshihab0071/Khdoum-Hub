import 'package:flutter/material.dart';

import 'colors.dart';

class AppFonts {
  AppFonts._();

  /// Alumni Sans — every UI string (titles included), per the hub preview.
  /// Bundled weights: Regular (400), Bold (700), Black (900).
  static const String primary = 'Alumni Sans';

  /// Kept for older call sites; titles now use Alumni Sans Black.
  static const String display = primary;
}

class AppTextStyles {
  AppTextStyles._();

  static TextStyle label({double fontSize = 17, FontWeight fontWeight = FontWeight.w400}) {
    return TextStyle(fontFamily: AppFonts.primary, fontSize: fontSize, fontWeight: fontWeight, color: kTextDark);
  }

  static TextStyle body({double fontSize = 17, Color color = kTextMuted}) {
    return TextStyle(fontFamily: AppFonts.primary, fontSize: fontSize, fontWeight: FontWeight.w400, color: color);
  }

  static TextStyle title({double fontSize = 20, FontWeight fontWeight = FontWeight.w900}) {
    return TextStyle(fontFamily: AppFonts.primary, fontSize: fontSize, fontWeight: fontWeight, color: kTextDark, height: 1);
  }

  static TextStyle hint({double fontSize = 17}) {
    return TextStyle(fontFamily: AppFonts.primary, fontSize: fontSize, fontWeight: FontWeight.w400, color: kGray);
  }

  static TextStyle chip({double fontSize = 12, FontWeight fontWeight = FontWeight.w700}) {
    return TextStyle(fontFamily: AppFonts.primary, fontSize: fontSize, fontWeight: fontWeight);
  }

  /// Uppercase field / tile label (e.g. "PICK UP GOVERNORATE").
  static TextStyle eyebrow({double fontSize = 11.5, Color color = kTextDark}) {
    return TextStyle(
      fontFamily: AppFonts.primary,
      fontSize: fontSize,
      fontWeight: FontWeight.w500,
      letterSpacing: fontSize * 0.08,
      color: color,
      height: 1.1,
    );
  }

  /// Uppercase heading used for page titles and section cards.
  static TextStyle heading({double fontSize = 26, Color color = kTextDark}) {
    return TextStyle(
      fontFamily: AppFonts.primary,
      fontSize: fontSize,
      fontWeight: FontWeight.w600,
      letterSpacing: fontSize * 0.01,
      color: color,
      height: 0.95,
    );
  }

  /// Bold UI text (buttons, row titles).
  static TextStyle strong({double fontSize = 18, Color color = kTextDark}) {
    return TextStyle(fontFamily: AppFonts.primary, fontSize: fontSize, fontWeight: FontWeight.w700, color: color);
  }
}
