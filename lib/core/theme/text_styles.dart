import 'package:flutter/material.dart';

import 'colors.dart';

class AppTextStyles {
  AppTextStyles._();

  static const String _fontFamily = 'Roboto';

  static TextStyle label({double fontSize = 17, FontWeight fontWeight = FontWeight.w400}) {
    return TextStyle(
      fontFamily: _fontFamily,
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: kTextDark,
    );
  }

  static TextStyle body({double fontSize = 15, Color color = kTextMuted}) {
    return TextStyle(
      fontFamily: _fontFamily,
      fontSize: fontSize,
      fontWeight: FontWeight.w400,
      color: color,
    );
  }

  static TextStyle title({double fontSize = 20, FontWeight fontWeight = FontWeight.w700}) {
    return TextStyle(
      fontFamily: _fontFamily,
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: kTextDark,
    );
  }

  static TextStyle hint({double fontSize = 15}) {
    return TextStyle(
      fontFamily: _fontFamily,
      fontSize: fontSize,
      fontWeight: FontWeight.w400,
      color: kGray,
    );
  }

  static TextStyle chip({double fontSize = 12, FontWeight fontWeight = FontWeight.w600}) {
    return TextStyle(
      fontFamily: _fontFamily,
      fontSize: fontSize,
      fontWeight: fontWeight,
    );
  }
}
