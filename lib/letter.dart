import 'package:flutter/widgets.dart';

import 'check.dart';
import 'data/database.dart';
import 'data/draft.dart';
import 'language.dart';
import 'ltr_numbers.dart';
import 'workflow.dart';

// One paragraph of the letter: the formal Urdu text and its meaning in the
// user's language. An edited paragraph has no meaning, as we cannot know it.
class LetterPart {
  const LetterPart(this.key, this.urdu, this.meaning);

  final String key;
  final String urdu;
  final String? meaning;
}

// Edited paragraphs are saved in the draft under these keys.
String editKey(String part) => 'letter.$part';

// The fixed template with the user's answers in its slots.
// TODO-VERIFY: wording to be checked by an Urdu reviewer before release.
List<LetterPart> buildLetter({
  required Workflow workflow,
  required Draft draft,
  required Profile profile,
  required Locale language,
  required DateTime now,
}) {
  final answers = workflow.visibleAnswers(draft.answers);
  final isEnglish = language == english;
  final ref = '${answers['refNo'] ?? ''}';
  final month = '${answers['month'] ?? ''}';
  final monthUr = month.isEmpty ? '' : monthName(month, urdu);
  final monthMeaning = month.isEmpty
      ? ''
      : monthName(month, isEnglish ? english : romanUrdu);
  final billed = answers['billedAmount'];
  final usual = answers['usualAmount'];
  final issue = '${answers['issue'] ?? ''}'.trim();
  final date = dayName(now, urdu);
  final dateMeaning = dayName(now, english);
  final docs = workflow
      .visibleDocs(draft.answers)
      .where((d) => draft.ticks.contains(d.key))
      .toList();

  var body =
      'جناب عالی! گزارش ہے کہ ماہ $monthUr کے بل میں $billed روپے درج ہیں';
  var bodyMeaning = isEnglish
      ? 'Sir, the bill for $monthMeaning shows Rs $billed'
      : 'Janab, $monthMeaning ke bill mein $billed rupay likhe hain';
  if (usual != null && '$usual'.isNotEmpty) {
    body += '، جبکہ عام طور پر میرا بل $usual روپے آتا ہے';
    bodyMeaning += isEnglish
        ? ', while my usual bill is Rs $usual'
        : ', jab ke aam tor par mera bill $usual rupay aata hai';
  }
  body += '۔ $issue';
  bodyMeaning += '. $issue';

  final parts = [
    LetterPart(
      'to',
      'بخدمت جناب ایس ڈی او صاحب،\nلیسکو سب ڈویژن',
      isEnglish
          ? 'To the SDO, LESCO subdivision'
          : 'SDO sahib, LESCO subdivision ke naam',
    ),
    LetterPart(
      'subject',
      'عنوان: غلط بجلی بل کی درستگی کی درخواست',
      isEnglish
          ? 'Subject: request to correct a wrong electricity bill'
          : 'Unwan: ghalat bijli bill theek karne ki darkhwast',
    ),
    LetterPart(
      'details',
      'ریفرنس نمبر: $ref\nبل کا مہینہ: $monthUr',
      isEnglish
          ? 'Reference number: $ref\nBill month: $monthMeaning'
          : 'Reference number: $ref\nBill ka mahina: $monthMeaning',
    ),
    LetterPart('body', body, bodyMeaning),
    LetterPart(
      'request',
      'لہٰذا آپ سے درخواست ہے کہ میرے بل کی جانچ کر کے اسے درست فرمایا جائے۔ آپ کی بڑی مہربانی ہوگی۔',
      isEnglish
          ? 'So please check my bill and correct it. I will be very grateful.'
          : 'Is liye guzarish hai ke mere bill ki jaanch kar ke usay theek kiya jaye. Aap ki bari meharbani hogi.',
    ),
    if (docs.isNotEmpty)
      LetterPart(
        'enclosures',
        'منسلکات: ${docs.map((d) => pick(d.label, urdu)).join('، ')}',
        '${isEnglish ? 'Attached' : 'Saath lagaye gaye'}: ${docs.map((d) => pick(d.label, language)).join(', ')}',
      ),
    LetterPart(
      'closing',
      'العارض\nنام: ${profile.nameUr}\nشناختی کارڈ نمبر: ${profile.cnic}\nموبائل نمبر: ${profile.phone}\nتاریخ: $date\nدستخط: ____________',
      isEnglish
          ? 'Yours, ${profile.nameRoman}\nCNIC: ${profile.cnic}\nMobile: ${profile.phone}\nDate: $dateMeaning\nSignature: ____________'
          : 'Aap ka, ${profile.nameRoman}\nShanakhti card: ${profile.cnic}\nMobile: ${profile.phone}\nTareekh: $dateMeaning\nDastakhat: ____________',
    ),
  ];

  return [
    for (final part in parts)
      if (draft.answers[editKey(part.key)] case final String edited)
        LetterPart(part.key, edited, null)
      else
        part,
  ];
}

String escapeHtml(String text) => text
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll("'", '&#39;');

// A4 page, right to left, with the Urdu font inside the file so the phone
// needs no internet to make the PDF.
String letterHtml(List<LetterPart> parts, String fontBase64) {
  final paragraphs = [
    for (final part in parts)
      '<p class="${part.key}">${escapeHtml(ltrNumbers(part.urdu)).replaceAll('\n', '<br>')}</p>',
  ].join('\n');
  return '''<!DOCTYPE html>
<html lang="ur" dir="rtl">
<head>
<meta charset="utf-8">
<style>
@font-face { font-family: 'Nastaliq'; src: url(data:font/ttf;base64,$fontBase64); }
@page { size: A4; margin: 2.5cm; }
body { margin: 0; font-family: 'Nastaliq', serif; font-size: 14pt; line-height: 2.3; direction: rtl; text-align: right; }
p { margin: 0 0 14pt 0; }
.subject { font-weight: bold; }
.closing { margin-top: 28pt; }
</style>
</head>
<body>
$paragraphs
</body>
</html>''';
}

// A short letter to the XEN when the SDO has not answered.
// TODO-VERIFY: wording to be checked by an Urdu reviewer before release.
List<LetterPart> buildFollowUp({
  required Complaint complaint,
  required Profile profile,
  required DateTime now,
}) {
  final first = complaint.submittedAt ?? complaint.createdAt;
  final firstDate = dayName(first, urdu);
  final receipt = complaint.receipt == null
      ? ''
      : '\nرسید نمبر: ${complaint.receipt}';
  return [
    const LetterPart('to', 'بخدمت جناب ایکسین صاحب،\nلیسکو ڈویژن', null),
    const LetterPart(
      'subject',
      'عنوان: غلط بل کی شکایت پر کارروائی نہ ہونے کے بارے میں',
      null,
    ),
    LetterPart(
      'details',
      'ریفرنس نمبر: ${complaint.refNo}\nپہلی درخواست کی تاریخ: $firstDate$receipt',
      null,
    ),
    LetterPart(
      'body',
      'جناب عالی! گزارش ہے کہ میں نے $firstDate کو ایس ڈی او صاحب کو غلط بل کی درستگی کی درخواست دی تھی، مگر ابھی تک کوئی جواب نہیں ملا۔ پہلی درخواست کی کاپی ساتھ لگی ہے۔',
      null,
    ),
    const LetterPart(
      'request',
      'لہٰذا آپ سے درخواست ہے کہ اس معاملے پر جلد کارروائی کا حکم دیا جائے۔ آپ کی بڑی مہربانی ہوگی۔',
      null,
    ),
    LetterPart(
      'closing',
      'العارض\nنام: ${profile.nameUr}\nشناختی کارڈ نمبر: ${profile.cnic}\nموبائل نمبر: ${profile.phone}\nتاریخ: ${dayName(now, urdu)}\nدستخط: ____________',
      null,
    ),
  ];
}
