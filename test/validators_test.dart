import 'package:darkhwast/validators.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('CNIC needs 13 digits with dashes', () {
    expect(isValidCnic('35202-1234567-1'), true);
    expect(isValidCnic('35202-12345'), false);
    expect(isValidCnic('3520212345671'), false);
    expect(isValidCnic('35202-1234567-12'), false);
    expect(isValidCnic(''), false);
  });

  test('mobile number is accepted in the ways people write it', () {
    for (final text in [
      '0300-1234567',
      '03001234567',
      '300 1234567',
      '+92 300 1234567',
      '00923001234567',
      '۰۳۰۰۱۲۳۴۵۶۷',
    ]) {
      expect(formatMobile(text), '0300-1234567', reason: text);
    }
  });

  test('other numbers are refused', () {
    for (final text in [
      '',
      '0300-123456',
      '0300-12345678',
      '042-35885686',
      '+1 650 555 1234',
    ]) {
      expect(formatMobile(text), null, reason: text);
    }
  });

  test('Urdu letters are found', () {
    expect(hasUrduLetters('عمران احمد'), true);
    expect(hasUrduLetters('Imran Ahmed'), false);
    expect(hasUrduLetters('۱۲۳'), false);
  });

  test('CNIC dashes are added while typing', () {
    TextEditingValue type(String text, [int? cursor]) {
      return CnicFormatter().formatEditUpdate(
        TextEditingValue.empty,
        TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(offset: cursor ?? text.length),
        ),
      );
    }

    expect(type('35202').text, '35202');
    expect(type('352021').text, '35202-1');
    expect(type('3520212345671').text, '35202-1234567-1');
    expect(type('35202123456719999').text, '35202-1234567-1');
    expect(type('۳۵۲۰۲۱۲۳۴۵۶۷۱').text, '35202-1234567-1');
    // the cursor stays after the third digit when fixing a mistake
    expect(type('3590212345671', 3).selection.end, 3);
  });
}
