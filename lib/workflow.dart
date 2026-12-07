import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'language.dart';

// Texts in the workflow file have one entry per app language.
String pick(Map<String, dynamic>? texts, Locale language) {
  if (texts == null) return '';
  final key = language == urdu
      ? 'ur'
      : language == english
      ? 'en'
      : 'roman';
  return texts[key] as String;
}

class Question {
  Question(Map<String, dynamic> json)
    : key = json['key'],
      type = json['type'],
      validate = json['validate'],
      hint = json['hint'],
      showIf = json['showIf'],
      required = json['required'] ?? false,
      voice = json['voice'] ?? false,
      short = json['short'],
      label = json['label'],
      placeholder = json['placeholder'],
      help = json['help'];

  final String key;
  final String type;
  final String? validate;
  final String? hint;
  final String? showIf;
  final bool required;
  final bool voice;
  final Map<String, dynamic> short;
  final Map<String, dynamic> label;
  final Map<String, dynamic>? placeholder;
  final Map<String, dynamic>? help;
}

class DocItem {
  DocItem(Map<String, dynamic> json)
    : key = json['key'],
      level = json['level'],
      copy = json['copy'],
      showIf = json['showIf'],
      label = json['label'],
      reason = json['reason'];

  final String key;
  final String level;
  final String copy;
  final String? showIf;
  final Map<String, dynamic> label;
  final Map<String, dynamic> reason;
}

class Workflow {
  Workflow(Map<String, dynamic> json)
    : id = json['id'],
      lastReviewed = DateTime.parse(json['lastReviewed']),
      source = json['source'],
      title = json['title'],
      shortTitle = json['shortTitle'],
      office = json['office'],
      minutes = json['minutes'],
      questions = [for (final q in json['questions']) Question(q)],
      checklist = [for (final d in json['checklist']) DocItem(d)];

  final String id;
  final DateTime lastReviewed;
  final Map<String, dynamic> source;
  final Map<String, dynamic> title;
  final Map<String, dynamic> shortTitle;
  final String office;
  final int minutes;
  final List<Question> questions;
  final List<DocItem> checklist;

  List<Question> visibleQuestions(Map<String, Object?> answers) =>
      questions.where((q) => showIfPasses(q.showIf, answers)).toList();

  // Answers of hidden questions are left out, so an old "yes" to a question
  // that is no longer asked cannot add a document or reach the letter.
  Map<String, Object?> visibleAnswers(Map<String, Object?> answers) {
    final keys = visibleQuestions(answers).map((q) => q.key).toSet();
    return {
      for (final entry in answers.entries)
        if (keys.contains(entry.key)) entry.key: entry.value,
    };
  }

  List<DocItem> visibleDocs(Map<String, Object?> answers) {
    final shown = visibleAnswers(answers);
    return checklist.where((d) => showIfPasses(d.showIf, shown)).toList();
  }
}

// Rules look like "usualAmount != null" or "hasPreviousBill == true".
// An empty answer counts as null.
bool showIfPasses(String? rule, Map<String, Object?> answers) {
  if (rule == null) return true;
  final match = RegExp(r'^(\w+) (==|!=) (\w+)$').firstMatch(rule.trim());
  if (match == null) throw FormatException('Unknown showIf rule: $rule');
  var value = answers[match[1]];
  if (value == '') value = null;
  final expected = switch (match[3]) {
    'null' => null,
    'true' => true,
    'false' => false,
    final text => text,
  };
  return match[2] == '==' ? value == expected : value != expected;
}

final workflowProvider = FutureProvider.family<Workflow, String>((
  ref,
  id,
) async {
  final text = await rootBundle.loadString('assets/workflows/$id.json');
  return Workflow(jsonDecode(text));
});
