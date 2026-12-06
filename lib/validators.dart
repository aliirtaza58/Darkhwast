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

// LESCO reference: 14 digits, sometimes with a U or R after them.
// TODO-VERIFY: check the format against a real LESCO bill.
bool isValidLescoRef(String text) {
  final clean = westernDigits(text).replaceAll(RegExp(r'[\s-]'), '');
  return RegExp(r'^\d{14}[UuRr]?$').hasMatch(clean);
}

// Gives the amount in rupees, or null if it is not a number above zero.
int? parseAmount(String text) {
  final clean = westernDigits(text).replaceAll(RegExp(r'[\s,]'), '');
  if (!RegExp(r'^\d+$').hasMatch(clean)) return null;
  final amount = int.parse(clean);
  return amount > 0 ? amount : null;
}

// Months are saved as 2026-11. The bill month cannot be in the future.
bool isPastOrThisMonth(String month, DateTime now) {
  final match = RegExp(r'^(\d{4})-(\d{2})$').firstMatch(month);
  if (match == null) return false;
  final year = int.parse(match[1]!);
  final number = int.parse(match[2]!);
  if (number < 1 || number > 12) return false;
  return year * 12 + number <= now.year * 12 + now.month;
}
