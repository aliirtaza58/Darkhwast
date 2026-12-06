// Keeps numbers like 35202-1234567-1 in the right order inside Urdu text.
// Without the hidden direction marks, Urdu lines show the parts reversed.
String ltrNumbers(String text) {
  return text.replaceAllMapped(
    RegExp(r'\d[\d\-:/ ]*\d'),
    (match) => '\u2066${match[0]}\u2069',
  );
}
