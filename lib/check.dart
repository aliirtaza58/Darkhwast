import 'package:flutter/widgets.dart';

import 'data/database.dart';
import 'data/draft.dart';
import 'l10n/app_localizations.dart';
import 'language.dart';
import 'validators.dart';
import 'workflow.dart';

const _monthsUr = [
  'جنوری',
  'فروری',
  'مارچ',
  'اپریل',
  'مئی',
  'جون',
  'جولائی',
  'اگست',
  'ستمبر',
  'اکتوبر',
  'نومبر',
  'دسمبر',
];
const _monthsEn = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

// 2026-11 becomes "November 2026", or the Urdu month name.
String monthName(String month, Locale language) {
  final parts = month.split('-');
  final names = language == urdu ? _monthsUr : _monthsEn;
  return '${names[int.parse(parts[1]) - 1]} ${parts[0]}';
}

String dayName(DateTime day, Locale language) {
  final names = language == urdu ? _monthsUr : _monthsEn;
  return '${day.day} ${names[day.month - 1]} ${day.year}';
}

// How a saved answer is shown back to the user.
String showAnswer(Object? value, AppLocalizations t, Locale language) {
  if (value == null) return '';
  if (value == true) return t.yes;
  if (value == false) return t.no;
  final text = '$value';
  if (RegExp(r'^\d{4}-\d{2}$').hasMatch(text)) return monthName(text, language);
  return text;
}

class Problem {
  Problem(this.title, this.value, this.example, this.fixPath);

  final String title;
  final String value;
  final String example;
  final String fixPath;
}

class CheckResult {
  CheckResult(this.problems, this.passed);

  final List<Problem> problems;
  final List<String> passed;
}

// Every rule of plan section 5.6. The PDF button stays locked until
// this gives no problems.
CheckResult checkApplication({
  required Workflow workflow,
  required Draft draft,
  required Profile? profile,
  required AppLocalizations t,
  required Locale language,
  required DateTime now,
}) {
  final problems = <Problem>[];
  final passed = <String>[];
  const profilePath = '/profile/setup';

  final nameUr = profile?.nameUr ?? '';
  if (hasUrduLetters(nameUr)) {
    passed.add(t.nameUrdu);
  } else {
    problems.add(
      Problem(t.missing(t.nameUrdu), nameUr, t.exampleUrduName, profilePath),
    );
  }

  final cnic = profile?.cnic ?? '';
  if (isValidCnic(cnic)) {
    passed.add(t.cnic);
  } else {
    final title = cnic.isEmpty ? t.missing(t.cnic) : t.notRight(t.cnic);
    problems.add(Problem(title, cnic, t.exampleCnic, profilePath));
  }

  final phone = profile?.phone ?? '';
  if (formatMobile(phone) != null) {
    passed.add(t.mobile);
  } else {
    final title = phone.isEmpty ? t.missing(t.mobile) : t.notRight(t.mobile);
    problems.add(Problem(title, phone, t.exampleMobile, profilePath));
  }

  final questions = workflow.visibleQuestions(draft.answers);
  for (var i = 0; i < questions.length; i++) {
    final question = questions[i];
    final name = pick(question.short, language);
    final value = draft.answers[question.key];
    final fixPath = '/apply/${workflow.id}/q/${i + 1}?fix=1';
    final empty = value == null || value == '';
    if (empty) {
      if (question.required) {
        problems.add(Problem(t.missing(name), '', t.exampleAnswer, fixPath));
      }
      continue;
    }
    final text = '$value';
    final (ok, example) = switch (question.validate) {
      'lesco_ref' => (isValidLescoRef(text), t.exampleRef),
      'amount' => (parseAmount(text) != null, t.exampleAmount),
      'past_month' => (isPastOrThisMonth(text, now), t.exampleMonth),
      _ => (true, ''),
    };
    if (ok) {
      passed.add(name);
    } else {
      problems.add(
        Problem(
          t.notRight(name),
          showAnswer(value, t, language),
          example,
          fixPath,
        ),
      );
    }
  }

  var docsOk = true;
  for (final doc in workflow.visibleDocs(draft.answers)) {
    if (doc.level == 'required' && !draft.ticks.contains(doc.key)) {
      docsOk = false;
      problems.add(
        Problem(
          t.docNotReady(pick(doc.label, language)),
          '',
          t.exampleDoc,
          '/apply/${workflow.id}/docs?fix=1',
        ),
      );
    }
  }
  if (docsOk) passed.add(t.docsTitle);

  return CheckResult(problems, passed);
}
