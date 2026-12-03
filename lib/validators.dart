import 'package:flutter/services.dart';

// Urdu keyboards type ۱۲۳, so change those to 123 first.
String westernDigits(String text) {
  return text.replaceAllMapped(RegExp('[۰-۹٠-٩]'), (match) {
    final code = match[0]!.codeUnitAt(0);
    return '${code >= 0x6F0 ? code - 0x6F0 : code - 0x660}';
  });
}

String digitsOnly(String text) {
  return westernDigits(text).replaceAll(RegExp(r'\D'), '');
}

bool isValidCnic(String text) => RegExp(r'^\d{5}-\d{7}-\d$').hasMatch(text);

// Turns 300 1234567, 03001234567 or +92 300 1234567 into 0300-1234567.
// Gives null when it is not a Pakistani mobile number.
String? formatMobile(String text) {
  final match = RegExp(r'^(?:0092|92|0)?(3\d{2})(\d{7})$')
      .firstMatch(digitsOnly(text));
  return match == null ? null : '0${match[1]}-${match[2]}';
}

bool hasUrduLetters(String text) => RegExp('[ء-ۓ]').hasMatch(text);

// Adds the CNIC dashes while typing: 35202-1234567-1
class CnicFormatter extends TextInputFormatter {
  String _withDashes(String digits) {
    if (digits.length > 12) {
      return '${digits.substring(0, 5)}-${digits.substring(5, 12)}-'
          '${digits.substring(12)}';
    }
    if (digits.length > 5) {
      return '${digits.substring(0, 5)}-${digits.substring(5)}';
    }
    return digits;
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = digitsOnly(newValue.text);
    if (digits.length > 13) digits = digits.substring(0, 13);
    // keep the cursor after the same digit
    final end = newValue.selection.end;
    var before = end < 0
        ? digits.length
        : digitsOnly(newValue.text.substring(0, end)).length;
    if (before > digits.length) before = digits.length;
    return TextEditingValue(
      text: _withDashes(digits),
      selection: TextSelection.collapsed(
        offset: _withDashes(digits.substring(0, before)).length,
      ),
    );
  }
}
