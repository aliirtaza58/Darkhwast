import 'letter.dart';
import 'validators.dart';

// The form from top to bottom: headings, printed text and boxes. Boxes the
// user removed are left out, and boxes Gemini forgot to place go at the end.
List<Map<String, dynamic>> formBlocks(Map<String, dynamic> form) {
  final fields = {
    for (final field in form['fields'] as List) field['id'] as int: field,
  };
  final placed = <int>{};
  final blocks = <Map<String, dynamic>>[];
  for (final block in form['blocks'] as List? ?? []) {
    if (block['type'] != 'field') {
      if ('${block['text']}'.trim().isNotEmpty) blocks.add(block);
    } else if (fields.containsKey(block['field']) &&
        placed.add(block['field'])) {
      blocks.add(block);
    }
  }
  if (blocks.isEmpty) {
    final title = form['title'] as Map;
    final rtl = form['direction'] == 'rtl';
    blocks.add({'type': 'heading', 'text': rtl ? title['ur'] : title['en']});
  }
  for (final id in fields.keys) {
    if (!placed.contains(id)) {
      blocks.add({'type': 'field', 'text': fields[id]['printed'], 'field': id});
    }
  }
  return blocks;
}

String _text(String text) =>
    '<span dir="${hasUrduLetters(text) ? 'rtl' : 'ltr'}">${escapeHtml(text)}</span>';

// A clean A4 copy of the scanned form with the user's answers in their boxes.
String filledFormHtml(
  Map<String, dynamic> form,
  Map<int, String> answers,
  String fontBase64,
) {
  final fields = {
    for (final field in form['fields'] as List) field['id'] as int: field,
  };
  final rtl = form['direction'] == 'rtl';
  final body = StringBuffer();
  for (final block in formBlocks(form)) {
    final text = '${block['text']}';
    if (block['type'] == 'heading') {
      body.writeln('<h1>${_text(text)}</h1>');
    } else if (block['type'] == 'text') {
      body.writeln('<p>${_text(text)}</p>');
    } else {
      final id = block['field'] as int;
      final value = fields[id]['kind'] == 'signature'
          ? ''
          : (answers[id] ?? '').trim();
      body.writeln(
        '<div class="field"><div class="label">${_text(text)}</div>'
        '<div class="box">${value.isEmpty ? '&nbsp;' : _text(value)}</div></div>',
      );
    }
  }
  return '''<!DOCTYPE html>
<html dir="${rtl ? 'rtl' : 'ltr'}">
<head>
<meta charset="utf-8">
<style>
@font-face { font-family: 'Nastaliq'; src: url(data:font/ttf;base64,$fontBase64); }
@page { size: A4; margin: 2cm; }
body { margin: 0; font-family: Arial, 'Nastaliq', sans-serif; font-size: 12pt; line-height: 1.8; text-align: ${rtl ? 'right' : 'left'}; }
h1 { font-size: 15pt; text-align: center; margin: 0 0 12pt 0; }
p { margin: 0 0 10pt 0; }
.field { margin: 0 0 10pt 0; }
.label { font-weight: bold; }
.box { border: 1px solid #000; padding: 4pt 8pt; min-height: 18pt; }
.note { margin-top: 24pt; font-size: 9pt; }
</style>
</head>
<body>
$body<p class="note">Made with Darkhwast, an independent helper. This is a typed copy of the form, not an official form.</p>
</body>
</html>''';
}
