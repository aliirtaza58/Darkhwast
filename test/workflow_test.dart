import 'dart:convert';
import 'dart:io';

import 'package:darkhwast/check.dart';
import 'package:darkhwast/data/database.dart';
import 'package:darkhwast/data/draft.dart';
import 'package:darkhwast/l10n/app_localizations.dart';
import 'package:darkhwast/language.dart';
import 'package:darkhwast/validators.dart';
import 'package:darkhwast/workflow.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

final workflow = Workflow(
  jsonDecode(File('assets/workflows/lesco_wrong_bill.json').readAsStringSync()),
);
final t = lookupAppLocalizations(romanUrdu);
final now = DateTime(2026, 12, 7);

const goodProfile = Profile(
  id: 1,
  nameUr: 'عمران احمد',
  nameRoman: 'Imran Ahmed',
  cnic: '35202-1234567-1',
  phone: '0300-1234567',
  city: 'lahore',
);

const goodDraft = Draft(
  answers: {
    'refNo': '12112531234567',
    'month': '2026-11',
    'billedAmount': '18,000',
    'usualAmount': '6000',
    'issue': 'Meter reading ghalat likhi gayi hai',
    'hasPreviousBill': true,
  },
  ticks: {'currentBill', 'cnicCopy'},
);

CheckResult check(Draft draft, [Profile? profile = goodProfile]) {
  return checkApplication(
    workflow: workflow,
    draft: draft,
    profile: profile,
    t: t,
    language: romanUrdu,
    now: now,
  );
}

void main() {
  group('workflow file', () {
    test('every text has Urdu, Roman Urdu and English', () {
      final raw = jsonDecode(
        File('assets/workflows/lesco_wrong_bill.json').readAsStringSync(),
      );
      void walk(Object? node) {
        if (node is Map) {
          if (node.containsKey('roman')) {
            expect(node.keys.toSet(), {'ur', 'roman', 'en'});
          }
          node.values.forEach(walk);
        } else if (node is List) {
          node.forEach(walk);
        }
      }

      walk(raw);
      expect(workflow.questions, hasLength(6));
    });

    test('showIf rules', () {
      expect(showIfPasses(null, {}), isTrue);
      expect(showIfPasses('usualAmount != null', {}), isFalse);
      expect(showIfPasses('usualAmount != null', {'usualAmount': ''}), isFalse);
      expect(
        showIfPasses('usualAmount != null', {'usualAmount': '6000'}),
        isTrue,
      );
      expect(showIfPasses('a == true', {'a': true}), isTrue);
      expect(showIfPasses('a == true', {'a': false}), isFalse);
      expect(() => showIfPasses('a > 3', {}), throwsFormatException);
    });

    test('the previous bill question and document follow the answers', () {
      expect(workflow.visibleQuestions({}), hasLength(5));
      expect(workflow.visibleQuestions({'usualAmount': '6000'}), hasLength(6));
      final keys = workflow
          .visibleDocs({'usualAmount': '6000', 'hasPreviousBill': true})
          .map((d) => d.key);
      expect(keys, contains('previousBill'));
      expect(
        workflow.visibleDocs({}).map((d) => d.key),
        isNot(contains('previousBill')),
      );
      // the usual bill was removed, so the old yes no longer counts
      final stale = workflow.visibleDocs({'hasPreviousBill': true});
      expect(stale.map((d) => d.key), isNot(contains('previousBill')));
    });
  });

  group('validators', () {
    test('LESCO reference number', () {
      expect(isValidLescoRef('12112531234567'), isTrue);
      expect(isValidLescoRef('12 11253 1234567 U'), isTrue);
      expect(isValidLescoRef('١٢١١٢٥٣١٢٣٤٥٦٧'), isTrue);
      expect(isValidLescoRef('1211253123456'), isFalse);
      expect(isValidLescoRef('12112531234567X'), isFalse);
      expect(isValidLescoRef(''), isFalse);
    });

    test('amounts', () {
      expect(parseAmount('18,000'), 18000);
      expect(parseAmount('۱۸۰۰۰'), 18000);
      expect(parseAmount('0'), isNull);
      expect(parseAmount('-500'), isNull);
      expect(parseAmount('atharah hazaar'), isNull);
      expect(parseAmount(''), isNull);
    });

    test('bill month', () {
      expect(isPastOrThisMonth('2026-12', now), isTrue);
      expect(isPastOrThisMonth('2025-01', now), isTrue);
      expect(isPastOrThisMonth('2027-01', now), isFalse);
      expect(isPastOrThisMonth('2026-13', now), isFalse);
      expect(isPastOrThisMonth('November', now), isFalse);
    });
  });

  group('check report', () {
    test('a complete application passes', () {
      final result = check(goodDraft);
      expect(result.problems, isEmpty);
      expect(result.passed, hasLength(10));
    });

    test('a pending answer and a missing document are problems', () {
      final result = check(
        const Draft(
          answers: {
            'refNo': '12112531234567',
            'month': '2026-11',
            'billedAmount': '18000',
            'issue': 'Reading ghalat hai',
          },
          pending: {'usualAmount'},
          ticks: {'currentBill'},
        ),
      );
      expect(result.problems.map((p) => p.title), [
        'Shanakhti card (CNIC) tayyar nahi',
      ]);
      expect(
        result.problems.single.fixPath,
        '/apply/lesco_wrong_bill/docs?fix=1',
      );
    });

    test('wrong answers point to their question', () {
      final result = check(
        Draft(
          answers: {
            ...goodDraft.answers,
            'refNo': '1211',
            'month': '2027-02',
            'billedAmount': '0',
          },
          ticks: goodDraft.ticks,
        ),
      );
      expect(result.problems.map((p) => p.fixPath), [
        '/apply/lesco_wrong_bill/q/1?fix=1',
        '/apply/lesco_wrong_bill/q/2?fix=1',
        '/apply/lesco_wrong_bill/q/3?fix=1',
      ]);
      expect(result.problems[1].value, 'February 2027');
    });

    test('a missing Urdu name and a bad CNIC send the user to the profile', () {
      final result = check(
        goodDraft,
        const Profile(
          id: 1,
          nameUr: '',
          nameRoman: 'Imran',
          cnic: '35202-12',
          phone: '0300-1234567',
          city: 'lahore',
        ),
      );
      expect(result.problems.map((p) => p.title), [
        'Naam (Urdu) nahi likha',
        'Shanakhti card (CNIC) theek nahi',
      ]);
      expect(
        result.problems.every((p) => p.fixPath == '/profile/setup'),
        isTrue,
      );
    });

    test('no profile and no answers lists every required item', () {
      final result = check(const Draft(), null);
      // 3 profile items, 4 required questions, 2 documents
      expect(result.problems, hasLength(9));
    });
  });

  test('a draft is saved and read back', () async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    ProviderContainer open() => ProviderContainer(
      overrides: [databaseProvider.overrideWithValue(database)],
    );
    final first = open();
    final notifier = first.read(draftProvider('lesco_wrong_bill').notifier);
    await first.read(draftProvider('lesco_wrong_bill').future);
    await notifier.answer('refNo', '12112531234567');
    await notifier.later('usualAmount');
    await notifier.tick('cnicCopy', true);
    await notifier.goTo(3);
    first.dispose();

    final second = open();
    addTearDown(second.dispose);
    final draft = await second.read(draftProvider('lesco_wrong_bill').future);
    expect(draft.answers, {'refNo': '12112531234567'});
    expect(draft.pending, {'usualAmount'});
    expect(draft.ticks, {'cnicCopy'});
    expect(draft.step, 3);

    await second
        .read(draftProvider('lesco_wrong_bill').notifier)
        .answer('usualAmount', '6000');
    expect(
      second.read(draftProvider('lesco_wrong_bill')).value!.pending,
      isEmpty,
    );
  });
}
