import 'package:darkhwast/filled_form.dart';
import 'package:darkhwast/services/scanner.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the label decides when Gemini calls a CNIC or date box text', () {
    expect(guessKind('CNIC No.', 'text'), 'cnic');
    expect(guessKind('شناختی کارڈ نمبر', 'text'), 'cnic');
    expect(guessKind('Date of birth', 'number'), 'date');
    expect(guessKind('Cell No.', 'text'), 'mobile');
    expect(guessKind('CNIC Issue Date', 'text'), 'date');
    expect(guessKind('Telephone (PTCL)', 'text'), 'text');
    expect(guessKind('Clinic name', 'text'), 'text');
    expect(guessKind('Updated address', 'address'), 'address');
    expect(guessKind('Anything', 'made up'), 'text');
  });

  test('the digital form keeps the order and escapes answers', () {
    final form = {
      'title': {'ur': 'فارم', 'roman': 'Form', 'en': 'Form'},
      'direction': 'ltr',
      'fields': [
        {'id': 0, 'printed': 'Name', 'kind': 'name'},
        {'id': 2, 'printed': 'Sign', 'kind': 'signature'},
        {'id': 3, 'printed': 'Remarks', 'kind': 'text'},
      ],
      'blocks': [
        {'type': 'heading', 'text': 'APPLICATION', 'field': -1},
        {'type': 'field', 'text': 'Name', 'field': 0},
        // box 1 was removed by the user
        {'type': 'field', 'text': 'Father', 'field': 1},
        {'type': 'field', 'text': 'Sign', 'field': 2},
      ],
    };
    final blocks = formBlocks(form);
    expect(blocks.map((b) => b['text']), [
      'APPLICATION',
      'Name',
      'Sign',
      'Remarks',
    ]);
    final html = filledFormHtml(form, {0: '<Ali>', 2: 'x', 3: ''}, 'FONT');
    expect(html, contains('&lt;Ali&gt;'));
    expect(html, isNot(contains('Father')));
    expect(html, isNot(contains('>x<')));
    expect(html, contains('not an official form'));
  });

  test('a form with no blocks still gets a heading and all its boxes', () {
    final blocks = formBlocks({
      'title': {'ur': 'فارم', 'roman': 'Form', 'en': 'Form'},
      'direction': 'rtl',
      'fields': [
        {'id': 0, 'printed': 'نام', 'kind': 'name'},
      ],
    });
    expect(blocks.map((b) => b['text']), ['فارم', 'نام']);
  });
}
