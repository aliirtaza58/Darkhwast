import 'package:darkhwast/number_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('spoken amounts in Roman Urdu', () {
    expect(spokenAmount('atharah hazaar'), 18000);
    expect(spokenAmount('athara hazar'), 18000);
    expect(spokenAmount('athaarah hazaar paanch sau rupay'), 18500);
    expect(spokenAmount('chhe hazaar'), 6000);
    expect(spokenAmount('aik lakh bees hazaar'), 120000);
    expect(spokenAmount('do sau pachaas'), 250);
    expect(spokenAmount('sau'), 100);
    expect(spokenAmount('hazaar'), 1000);
  });

  test('spoken amounts in Urdu letters and digits', () {
    expect(spokenAmount('اٹھارہ ہزار'), 18000);
    expect(spokenAmount('بل اٹھارہ ہزار پانچ سو روپے آیا'), 18500);
    expect(spokenAmount('18 ہزار'), 18000);
    expect(spokenAmount('18,000'), 18000);
    expect(spokenAmount('۱۸۰۰۰ روپے'), 18000);
    expect(spokenAmount('ننانوے'), 99);
  });

  test('no number gives null', () {
    expect(spokenAmount('pata nahi'), isNull);
    expect(spokenAmount(''), isNull);
    expect(spokenDigits('bill ghalat hai'), isNull);
  });

  test('reference numbers said number by number', () {
    expect(spokenDigits('baarah gyaarah do paanch teen'), '1211253');
    expect(spokenDigits('بارہ گیارہ دو پانچ تین'), '1211253');
    expect(spokenDigits('12 11253 1234567 U'), '12112531234567U');
    expect(spokenDigits('ek do teen'), '123');
  });

  test('every number word from 0 to 99 is read back', () {
    for (var i = 0; i < numberWords.length; i++) {
      expect(spokenAmount(numberWords[i].$1), i, reason: numberWords[i].$1);
      expect(spokenAmount(numberWords[i].$2), i, reason: numberWords[i].$2);
    }
    expect(numberWords, hasLength(100));
    // the table and the Roman spelling clean-up must not mix two numbers up
    for (final pair in [
      ('teen', 3),
      ('tees', 30),
      ('saat', 7),
      ('saath', 60),
      ('sattar', 70),
      ('satrah', 17),
      ('nau', 9),
      ('nabbe', 90),
      ('assi', 80),
      ('aath', 8),
    ]) {
      expect(spokenAmount(pair.$1), pair.$2, reason: pair.$1);
    }
  });
}
