import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../l10n/app_localizations.dart';
import '../language.dart';
import '../workflow.dart';

class Speaker {
  final _tts = FlutterTts();

  Future<void> speak(String text, {required bool english}) async {
    await _tts.stop();
    await _tts.setLanguage(english ? 'en-US' : 'ur-PK');
    await _tts.speak(text);
  }
}

final speakerProvider = Provider<Speaker>((ref) => Speaker());

// Roman Urdu is read from the Urdu text, because the voice cannot
// say Urdu words written in English letters.
void readAloud(WidgetRef ref, String Function(AppLocalizations) pick) {
  final isEnglish = ref.read(languageProvider) == english;
  final texts = lookupAppLocalizations(isEnglish ? english : urdu);
  ref.read(speakerProvider).speak(pick(texts), english: isEnglish);
}

// Reads a text from the workflow file, in Urdu or English.
void readAloudText(WidgetRef ref, Map<String, dynamic> texts) {
  final isEnglish = ref.read(languageProvider) == english;
  ref
      .read(speakerProvider)
      .speak(pick(texts, isEnglish ? english : urdu), english: isEnglish);
}
