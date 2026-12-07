import 'dart:convert';
import 'dart:io';

import 'package:darkhwast/data/database.dart';
import 'package:darkhwast/l10n/app_localizations.dart';
import 'package:darkhwast/language.dart';
import 'package:darkhwast/ltr_numbers.dart';
import 'package:darkhwast/theme.dart';
import 'package:darkhwast/widgets/darkhwast_button.dart';
import 'package:darkhwast/widgets/error_card.dart';
import 'package:darkhwast/widgets/option_card.dart';
import 'package:darkhwast/widgets/speaker_button.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'helpers.dart';

Widget wrap(Widget child, {Locale locale = romanUrdu, double textScale = 1}) {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  return ProviderScope(
    overrides: [
      databaseProvider.overrideWithValue(AppDatabase(NativeDatabase.memory())),
    ],
    child: MaterialApp(
      locale: locale,
      theme: buildTheme(urduScript: locale == urdu),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: Scaffold(body: SingleChildScrollView(child: child)),
        ),
      ),
    ),
  );
}

void main() {
  test('all language files have the same texts', () {
    Set<String> keys(String name) {
      final file = File('lib/l10n/$name').readAsStringSync();
      final texts = jsonDecode(file) as Map<String, dynamic>;
      return texts.keys.where((key) => !key.startsWith('@')).toSet();
    }

    expect(keys('app_ur_Latn.arb'), keys('app_ur.arb'));
    expect(keys('app_en.arb'), keys('app_ur.arb'));
  });

  testWidgets('button is 56 high and only works when enabled', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      wrap(
        Column(
          children: [
            DarkhwastButton(label: 'on', onPressed: () => taps++),
            DarkhwastButton.secondary(label: 'two', onPressed: () => taps++),
            const DarkhwastButton(label: 'off', onPressed: null),
          ],
        ),
      ),
    );
    for (final label in ['on', 'two', 'off']) {
      expect(
        tester.getSize(find.widgetWithText(DarkhwastButton, label)).height,
        56,
      );
      await tester.tap(find.text(label));
    }
    expect(taps, 2);
  });

  testWidgets('speaker button is at least 44 wide and has a label', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(SpeakerButton(text: 'Nayi Darkhwast', onPressed: () {})),
    );
    expect(
      tester.getSize(find.byType(SpeakerButton)).shortestSide,
      greaterThanOrEqualTo(44),
    );
    expect(find.byTooltip('Sunein: Nayi Darkhwast'), findsOneWidget);
  });

  test('times and counts are kept whole inside Urdu text', () {
    expect(ltrNumbers('دوبارہ 0:45'), 'دوبارہ \u20660:45\u2069');
    expect(ltrNumbers('سوال 1 / 6'), 'سوال \u20661 / 6\u2069');
  });

  testWidgets('CNIC keeps its order inside Urdu text', (tester) async {
    const cnic = '35202-1234567-1';
    final text = ltrNumbers('جیسے $cnic');
    await tester.pumpWidget(wrap(Text(text), locale: urdu));
    final paragraph = tester.renderObject<RenderParagraph>(find.text(text));
    double left(String part) {
      final start = text.indexOf(part);
      return paragraph
          .getBoxesForSelection(
            TextSelection(baseOffset: start, extentOffset: start + part.length),
          )
          .first
          .left;
    }

    expect(left('35202'), lessThan(left('1234567')));
  });

  testWidgets('error card shows (khali) for an empty answer', (tester) async {
    var fixed = false;
    await tester.pumpWidget(
      wrap(
        ErrorCard(
          title: 'Phone number nahi likha',
          userValue: '',
          correctExample: '11 hindsay, jaise 0300-1234567',
          onFix: () => fixed = true,
          onSpeak: () {},
        ),
      ),
    );
    expect(find.textContaining('(khali)', findRichText: true), findsOneWidget);
    await tester.tap(find.text('Theek karein'));
    expect(fixed, true);
  });

  for (final locale in [romanUrdu, urdu, english]) {
    testWidgets('cards fit a small phone with large text in $locale', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        wrap(
          Column(
            children: [
              OptionCard(
                icon: LucideIcons.pen,
                title: locale == urdu ? 'نئی درخواست' : 'Nayi Darkhwast',
                subtitle: locale == urdu
                    ? 'بجلی، سکول، بینک کی درخواست لکھیں'
                    : 'Bijli, school, bank ki darkhwast likhein',
                onTap: () {},
                onSpeak: () {},
                highlighted: true,
              ),
              ErrorCard(
                title: 'CNIC number adhoora hai',
                userValue: '35202-12345',
                correctExample: '13 hindsay, jaise 35202-1234567-1',
                onFix: () {},
                onSpeak: () {},
              ),
            ],
          ),
          locale: locale,
          textScale: 2,
        ),
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('each language has its own text and reading direction', (
    tester,
  ) async {
    await openApp(tester);
    await tester.pumpAndSettle();
    Future<void> check(String name, String next, TextDirection side) async {
      await tester.ensureVisible(find.text(name));
      await tester.tap(find.text(name));
      await tester.pumpAndSettle();
      final button = find.widgetWithText(DarkhwastButton, next);
      expect(Directionality.of(tester.element(button)), side);
    }

    await check('Roman Urdu', 'Aage chalein', TextDirection.ltr);
    await check('اردو', 'آگے چلیں', TextDirection.rtl);
    await check('English', 'Continue', TextDirection.ltr);
  });
}
