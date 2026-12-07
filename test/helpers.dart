import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:darkhwast/app.dart';
import 'package:darkhwast/data/database.dart';
import 'package:darkhwast/language.dart';
import 'package:darkhwast/letter.dart';
import 'package:darkhwast/router.dart';
import 'package:darkhwast/services/auth_service.dart';
import 'package:darkhwast/services/pdf.dart';
import 'package:darkhwast/services/reminders.dart';
import 'package:darkhwast/services/scanner.dart';
import 'package:darkhwast/services/speaker.dart';
import 'package:darkhwast/services/voice.dart';
import 'package:darkhwast/workflow.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeAuth implements AuthService {
  @override
  String phone = '';
  @override
  bool signedIn = false;
  LoginError? sendError;
  int codesSent = 0;
  final _changes = StreamController<bool>.broadcast();

  @override
  Stream<bool> get signedInChanges => _changes.stream;

  @override
  Future<void> sendCode(String mobile) async {
    final error = sendError;
    if (error != null) throw error;
    phone = mobile;
    codesSent++;
  }

  @override
  Future<void> verify(String code) async {
    if (code != '123456') throw LoginError.wrongCode;
    _changes.add(true);
  }

  bool deleted = false;

  @override
  Future<void> deleteAccount() async {
    deleted = true;
    signedIn = false;
  }
}

class FakeSpeaker implements Speaker {
  @override
  final slow = false;
  final spoken = <String>[];

  @override
  Future<void> speak(String text, {required bool english}) async {
    spoken.add(text);
  }
}

// Hears the given words, or fails with the given error.
class FakeVoice implements Voice {
  String words = '';
  VoiceError? error;
  int listens = 0;

  @override
  Future<void> listen({
    required bool english,
    required void Function(String words, bool done) onWords,
    required void Function(VoiceError error) onError,
    void Function(double level)? onLevel,
  }) async {
    listens++;
    final failure = error;
    failure == null ? onWords(words, true) : onError(failure);
  }

  @override
  Future<void> stop() async {}

  @override
  Future<void> cancel() async {}
}

// Gives the given form as if Gemini read it, fails with the given error,
// or gives null when the camera is cancelled.
class FakeScanner implements Scanner {
  Map<String, dynamic>? form = {};
  ScanError? error;
  int scans = 0;

  @override
  Future<Map<String, dynamic>?> scan() async {
    scans++;
    final failure = error;
    if (failure != null) throw failure;
    return form;
  }

  @override
  Future<Map<String, dynamic>> readForm(Uint8List photo) async => form!;
}

class FakePdf implements PdfMaker {
  final made = <List<LetterPart>>[];
  int saved = 0;
  int shared = 0;

  @override
  Future<Uint8List?> make(List<LetterPart> parts) async {
    made.add(parts);
    return Uint8List.fromList([1, 2, 3]);
  }

  final forms = <Map<int, String>>[];

  @override
  Future<Uint8List?> makeForm(
    Map<String, dynamic> form,
    Map<int, String> answers,
  ) async {
    forms.add(answers);
    return Uint8List.fromList([1, 2, 3]);
  }

  @override
  Future<void> save(Uint8List bytes) async => saved++;

  @override
  Future<void> share(Uint8List bytes) async => shared++;
}

class FakeReminders implements Reminders {
  final scheduled = <int, DateTime>{};

  @override
  Future<void> schedule(
    int id,
    DateTime when,
    String title,
    String body,
  ) async {
    scheduled[id] = when;
  }

  @override
  Future<void> cancel(int id) async => scheduled.remove(id);

  @override
  Future<void> cancelAll() async => scheduled.clear();
}

Workflow loadWorkflow(String id) =>
    Workflow(jsonDecode(File('assets/workflows/$id.json').readAsStringSync()));

// Opens the app on a phone-sized screen.
Future<void> openApp(
  WidgetTester tester, {
  String path = '/welcome',
  Locale language = romanUrdu,
  AppDatabase? database,
  FakeAuth? auth,
  FakeSpeaker? speaker,
  FakeVoice? voice,
  FakePdf? pdf,
  FakeReminders? reminders,
  FakeScanner? scanner,
  Size size = const Size(360, 800),
}) {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  return tester.pumpWidget(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(
          database ?? AppDatabase(NativeDatabase.memory()),
        ),
        authProvider.overrideWithValue(auth ?? FakeAuth()),
        clearCacheProvider.overrideWithValue(() async {}),
        speakerProvider.overrideWithValue(speaker ?? FakeSpeaker()),
        voiceProvider.overrideWithValue(voice ?? FakeVoice()),
        pdfProvider.overrideWithValue(pdf ?? FakePdf()),
        remindersProvider.overrideWithValue(reminders ?? FakeReminders()),
        scannerProvider.overrideWithValue(scanner ?? FakeScanner()),
        startLanguageProvider.overrideWithValue(language),
        // the asset bundle does not finish loading under the test clock
        workflowProvider.overrideWith((ref, id) => loadWorkflow(id)),
      ],
      child: DarkhwastApp(router: createRouter(initialLocation: path)),
    ),
  );
}
