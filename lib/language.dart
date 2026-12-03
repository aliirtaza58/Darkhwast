import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'data/database.dart';

const english = Locale('en');
const urdu = Locale('ur');
const romanUrdu = Locale.fromSubtags(languageCode: 'ur', scriptCode: 'Latn');

const _saved = {'ur': urdu, 'roman': romanUrdu, 'en': english};

Locale? localeFromSetting(String? value) => _saved[value];

// The language read from the database when the app starts.
final startLanguageProvider = Provider<Locale>((ref) => romanUrdu);

class LanguageNotifier extends Notifier<Locale> {
  @override
  Locale build() => ref.read(startLanguageProvider);

  Future<void> set(Locale language) async {
    state = language;
    final name = _saved.entries.firstWhere((e) => e.value == language).key;
    await ref.read(databaseProvider).saveSetting('language', name);
  }
}

final languageProvider = NotifierProvider<LanguageNotifier, Locale>(
  LanguageNotifier.new,
);
