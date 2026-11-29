import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../theme/colors.dart';
import '../theme/text_styles.dart';
import 'custom_text.dart';

class Country {
  final String name;
  final String flag;
  final String dialCode;
  final String hintExample;

  /// Two-letter code shown in the field ("JO +962").
  final String code;

  const Country({
    required this.name,
    required this.flag,
    required this.dialCode,
    required this.hintExample,
    this.code = '',
  });

  static const List<Country> countries = [
    Country(name: 'Jordan', flag: '🇯🇴', dialCode: '+962', hintExample: '79*******', code: 'JO'),
    Country(name: 'UAE', flag: '🇦🇪', dialCode: '+971', hintExample: '54*******', code: 'AE'),
    Country(name: 'Pakistan', flag: '🇵🇰', dialCode: '+92', hintExample: '30*********', code: 'PK'),
  ];
}

/// Ensures [number] includes [dialCode] (e.g. `+962791234567`).
/// Accepts local numbers from [PhoneNumberTextField] (dial code shown as prefix only).
String formatPhoneWithDialCode(String number, {required String dialCode}) {
  var cleaned = number.trim().replaceAll(RegExp(r'[\s\-()]'), '');
  if (cleaned.isEmpty) return '';

  final normalizedDial = dialCode.trim().isEmpty
      ? '+962'
      : (dialCode.startsWith('+') ? dialCode.trim() : '+${dialCode.trim()}');
  final dialDigits = normalizedDial.replaceAll('+', '');

  if (cleaned.startsWith('+')) {
    return cleaned;
  }

  if (cleaned.startsWith(dialDigits)) {
    return '+$cleaned';
  }

  if (cleaned.startsWith('0')) {
    cleaned = cleaned.substring(1);
  }

  return '$normalizedDial$cleaned';
}

/// Dark pill phone field used on the navy sign-in card:
/// phone icon · "JO +962 ▾" · divider · number.
class PhoneNumberTextField extends StatelessWidget {
  final String? hintText;
  final Color? borderColor;
  final double? height;
  final double? hintTextSize;
  final TextEditingController? controller;
  final Country selectedCountry;
  final ValueChanged<Country> onCountryChanged;
  final bool enabled;

  const PhoneNumberTextField({
    super.key,
    this.hintText,
    this.borderColor,
    this.height,
    this.hintTextSize,
    this.controller,
    required this.selectedCountry,
    required this.onCountryChanged,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final fieldHeight = height ?? 54;
    final fontSize = hintTextSize ?? 18;
    final radius = BorderRadius.circular(999);
    OutlineInputBorder border(Color color) => OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: color, width: 1.5),
        );
    return SizedBox(
      height: fieldHeight,
      child: TextField(
        controller: controller,
        enabled: enabled,
        keyboardType: TextInputType.phone,
        cursorColor: kCream,
        style: AppTextStyles.body(color: kCream, fontSize: fontSize),
        decoration: InputDecoration(
          contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
          hintText: hintText ?? selectedCountry.hintExample,
          hintStyle: AppTextStyles.body(fontSize: fontSize, color: kMutedOnNavy),
          filled: true,
          fillColor: kNavyInk,
          prefixIconConstraints: BoxConstraints(minHeight: fieldHeight, minWidth: 0),
          prefixIcon: Padding(
            padding: const EdgeInsets.only(left: 16),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Semantics(
                  button: true,
                  label: 'Country code ${selectedCountry.name} ${selectedCountry.dialCode}',
                  child: InkWell(
                    onTap: enabled ? () => _showCountryActionSheet(context) : null,
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            selectedCountry.flag,
                            style: const TextStyle(fontSize: 20),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            selectedCountry.dialCode,
                            style: AppTextStyles.strong(fontSize: 18, color: kCream),
                          ),
                          const SizedBox(width: 2),
                          const Icon(Icons.keyboard_arrow_down_rounded, color: kCream, size: 20),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Container(width: 1, height: 24, color: kNavy3),
              ],
            ),
          ),
          enabledBorder: border(borderColor ?? kNavy3),
          focusedBorder: border(kSacredOrange),
          disabledBorder: border(borderColor ?? kNavy3),
        ),
      ),
    );
  }

  void _showCountryActionSheet(BuildContext context) {
    showCupertinoModalPopup(
      context: context,
      builder: (_) => CupertinoActionSheet(
        title: const CustomText(text: 'Select country code', fontWeight: FontWeight.w700),
        actions: Country.countries.map((country) {
          return CupertinoActionSheetAction(
            onPressed: () {
              onCountryChanged(country);
              if (context.mounted) {
                Navigator.pop(context);
              }
            },
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Text(country.flag, style: const TextStyle(fontSize: 34)),
                SizedBox(
                  width: 150,
                  child: CustomText(text: country.name, color: kNavy, fontSize: 18),
                ),
                CustomText(
                  text: country.dialCode,
                  fontWeight: FontWeight.w900,
                  fontSize: 18,
                  color: kSignalOrange,
                ),
              ],
            ),
          );
        }).toList(),
        cancelButton: CupertinoActionSheetAction(
          isDestructiveAction: true,
          onPressed: () => Navigator.pop(context),
          child: const CustomText(text: 'Cancel', fontSize: 18),
        ),
      ),
    );
  }
}
