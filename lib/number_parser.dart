import 'validators.dart';

// Urdu number words from 0 to 99, in Urdu letters and in Roman Urdu.
// TODO-VERIFY: spellings to be checked by the Urdu reviewer.
const numberWords = [
  ('صفر', 'sifar'),
  ('ایک', 'aik'),
  ('دو', 'do'),
  ('تین', 'teen'),
  ('چار', 'chaar'),
  ('پانچ', 'paanch'),
  ('چھ', 'chhe'),
  ('سات', 'saat'),
  ('آٹھ', 'aath'),
  ('نو', 'nau'),
  ('دس', 'das'),
  ('گیارہ', 'gyaarah'),
  ('بارہ', 'baarah'),
  ('تیرہ', 'terah'),
  ('چودہ', 'chaudah'),
  ('پندرہ', 'pandrah'),
  ('سولہ', 'solah'),
  ('سترہ', 'satrah'),
  ('اٹھارہ', 'athaarah'),
  ('انیس', 'unnees'),
  ('بیس', 'bees'),
  ('اکیس', 'ikkees'),
  ('بائیس', 'baais'),
  ('تئیس', 'teis'),
  ('چوبیس', 'chaubees'),
  ('پچیس', 'pachchees'),
  ('چھبیس', 'chhabbees'),
  ('ستائیس', 'sattaais'),
  ('اٹھائیس', 'athaais'),
  ('انتیس', 'untees'),
  ('تیس', 'tees'),
  ('اکتیس', 'ikattees'),
  ('بتیس', 'battees'),
  ('تینتیس', 'taintees'),
  ('چونتیس', 'chauntees'),
  ('پینتیس', 'paintees'),
  ('چھتیس', 'chhattees'),
  ('سینتیس', 'saintees'),
  ('اڑتیس', 'adtees'),
  ('انتالیس', 'untaalees'),
  ('چالیس', 'chaalees'),
  ('اکتالیس', 'iktaalees'),
  ('بیالیس', 'bayaalees'),
  ('تینتالیس', 'taintaalees'),
  ('چوالیس', 'chavaalees'),
  ('پینتالیس', 'paintaalees'),
  ('چھیالیس', 'chhiyaalees'),
  ('سینتالیس', 'saintaalees'),
  ('اڑتالیس', 'adtaalees'),
  ('انچاس', 'unchaas'),
  ('پچاس', 'pachaas'),
  ('اکیاون', 'ikyaavan'),
  ('باون', 'baavan'),
  ('تریپن', 'tirpan'),
  ('چوون', 'chauvan'),
  ('پچپن', 'pachpan'),
  ('چھپن', 'chhappan'),
  ('ستاون', 'sattaavan'),
  ('اٹھاون', 'athaavan'),
  ('انسٹھ', 'unsath'),
  ('ساٹھ', 'saath'),
  ('اکسٹھ', 'iksath'),
  ('باسٹھ', 'baasath'),
  ('ترسٹھ', 'tirsath'),
  ('چونسٹھ', 'chaunsath'),
  ('پینسٹھ', 'painsath'),
  ('چھیاسٹھ', 'chhiyaasath'),
  ('سڑسٹھ', 'sarsath'),
  ('اڑسٹھ', 'adsath'),
  ('انہتر', 'unhattar'),
  ('ستر', 'sattar'),
  ('اکہتر', 'ikhattar'),
  ('بہتر', 'bahattar'),
  ('تہتر', 'tihattar'),
  ('چوہتر', 'chauhattar'),
  ('پچھتر', 'pachhattar'),
  ('چھہتر', 'chhihattar'),
  ('ستتر', 'sathattar'),
  ('اٹھہتر', 'athhattar'),
  ('اناسی', 'unaasi'),
  ('اسی', 'assi'),
  ('اکیاسی', 'ikyaasi'),
  ('بیاسی', 'bayaasi'),
  ('تراسی', 'tiraasi'),
  ('چوراسی', 'chauraasi'),
  ('پچاسی', 'pachaasi'),
  ('چھیاسی', 'chhiyaasi'),
  ('ستاسی', 'sattaasi'),
  ('اٹھاسی', 'athaasi'),
  ('نواسی', 'navaasi'),
  ('نوے', 'nabbe'),
  ('اکیانوے', 'ikyaanve'),
  ('بانوے', 'baanve'),
  ('ترانوے', 'tiraanve'),
  ('چورانوے', 'chauraanve'),
  ('پچانوے', 'pachaanve'),
  ('چھیانوے', 'chhiyaanve'),
  ('ستانوے', 'sattaanve'),
  ('اٹھانوے', 'athaanve'),
  ('ننانوے', 'ninnaanve'),
];

const _multipliers = {
  'سو': 100,
  'sau': 100,
  'ہزار': 1000,
  'hazaar': 1000,
  'لاکھ': 100000,
  'lakh': 100000,
  'کروڑ': 10000000,
  'karor': 10000000,
};

// Roman Urdu is spelt in many ways (athara, atharah, athaarah), so
// double letters and a silent last "h" after a vowel are dropped.
// The "h" in saath (60) is kept, so it stays apart from saat (7).
String _roman(String word) {
  var clean = word.toLowerCase().replaceAllMapped(
    RegExp(r'(.)\1+'),
    (match) => match[1]!,
  );
  if (RegExp(r'[aeiou]h$').hasMatch(clean)) {
    clean = clean.substring(0, clean.length - 1);
  }
  return clean;
}

final _values = <String, int>{
  for (var i = 0; i < numberWords.length; i++) ...{
    numberWords[i].$1: i,
    _roman(numberWords[i].$2): i,
  },
  _roman('ek'): 1,
  _roman('chay'): 6,
  _roman('hazar'): 1000,
  _roman('so'): 100,
  _roman('crore'): 10000000,
};

List<String> _tokens(String text) {
  return westernDigits(text)
      // 18,000 is one number
      .replaceAll(RegExp(r'(?<=\d),(?=\d)'), '')
      .replaceAll(RegExp(r'[,،۔.?!]'), ' ')
      .split(RegExp(r'\s+'))
      .where((word) => word.isNotEmpty)
      .toList();
}

int? _value(String word) {
  if (RegExp(r'^\d+$').hasMatch(word)) return int.parse(word);
  return _values[word] ?? _values[_roman(word)] ?? _multipliers[word];
}

// "atharah hazaar paanch sau" or "اٹھارہ ہزار" gives 18500 or 18000.
// Words that are not numbers, such as "rupay", are skipped.
// Gives null when no number was said.
int? spokenAmount(String text) {
  var total = 0;
  var current = 0;
  var found = false;
  for (final word in _tokens(text)) {
    final value = _value(word);
    if (value == null) continue;
    found = true;
    if (value == 100) {
      current = (current == 0 ? 1 : current) * 100;
    } else if (value >= 1000 && !RegExp(r'^\d+$').hasMatch(word)) {
      total += (current == 0 ? 1 : current) * value;
      current = 0;
    } else {
      current += value;
    }
  }
  return found ? total + current : null;
}

// For reference numbers said number by number: "baarah gyaarah do" gives "12112".
// Gives null when no number was said.
String? spokenDigits(String text) {
  final digits = StringBuffer();
  for (final word in _tokens(text)) {
    final value = _value(word);
    if (RegExp(r'^\d+$').hasMatch(word)) {
      digits.write(word);
    } else if (value != null && value < 100) {
      digits.write(value);
    }
    // a letter such as U or R after the number is kept
    if (RegExp(r'^[UuRr]$').hasMatch(word)) digits.write(word.toUpperCase());
  }
  return digits.isEmpty ? null : digits.toString();
}
