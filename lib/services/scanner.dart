import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mlkit_document_scanner/google_mlkit_document_scanner.dart';

enum ScanError { noInternet, busy, notAForm, failed }

// Kinds of box. Some let the app fill in the profile or check the answer.
const fieldKinds = [
  'name',
  'father',
  'cnic',
  'mobile',
  'address',
  'date',
  'reference',
  'number',
  'signature',
  'text',
];

const _prompt = '''
You help people in Pakistan who cannot read or understand a paper form.
The photo shows a form. Find every box, line or blank the person must fill in
or sign, in the order they appear on the form. Only list what is really on
this form. Do not add fields that are not printed on it. Leave out parts
marked for office use only.

For each field give:
- printed: the label exactly as printed on the form, in its own language
- label: a short name for the field in Urdu script (ur), Roman Urdu (roman)
  and simple English (en)
- help: one or two short, simple sentences saying what to write there, in ur,
  roman and en, for someone with little schooling
- example: a short made-up example answer, or "" for signatures
- kind: one of name (the applicant's own name), father (father's or
  husband's name), cnic, mobile, address, date, reference (an electricity or
  gas bill reference or consumer number), number, signature, text

Also give title (the form's name) and purpose (one short sentence on what the
form is for) in ur, roman and en. Set readable to false and fields to an
empty list when the photo is not a form or cannot be read.
''';

Schema _threeLanguages() => Schema.object(
  properties: {
    'ur': Schema.string(),
    'roman': Schema.string(),
    'en': Schema.string(),
  },
);

final _formSchema = Schema.object(
  properties: {
    'readable': Schema.boolean(),
    'title': _threeLanguages(),
    'purpose': _threeLanguages(),
    'fields': Schema.array(
      items: Schema.object(
        properties: {
          'printed': Schema.string(),
          'label': _threeLanguages(),
          'help': _threeLanguages(),
          'example': Schema.string(),
          'kind': Schema.enumString(enumValues: fieldKinds),
        },
      ),
    ),
  },
);

// TODO-VERIFY: free tier model name, check it still works before release.
const geminiModel = 'gemini-3.5-flash-lite';

// Takes one photo of a form and asks Gemini what the form asks for.
// The photo goes to Google through Firebase, with no API key in the app,
// and is deleted from the phone straight after.
class Scanner {
  // Gives the form as JSON, or null when the user cancels the camera.
  Future<Map<String, dynamic>?> scan() async {
    final scanner = DocumentScanner(
      options: DocumentScannerOptions(
        documentFormats: {DocumentFormat.jpeg},
        mode: ScannerMode.full,
        pageLimit: 1,
        isGalleryImport: true,
      ),
    );
    String? path;
    try {
      final DocumentScanningResult result;
      try {
        result = await scanner.scanDocument();
      } on PlatformException catch (error) {
        if (error.message == 'Operation cancelled') return null;
        rethrow;
      }
      final images = result.images ?? [];
      if (images.isEmpty) return null;
      path = images.first;
      return await readForm(await File(path).readAsBytes());
    } finally {
      if (path != null && File(path).existsSync()) File(path).deleteSync();
      await scanner.close();
    }
  }

  Future<Map<String, dynamic>> readForm(Uint8List photo) async {
    final model = FirebaseAI.googleAI().generativeModel(
      model: geminiModel,
      generationConfig: GenerationConfig(
        responseMimeType: 'application/json',
        responseSchema: _formSchema,
        temperature: 0.2,
      ),
    );
    final GenerateContentResponse response;
    try {
      response = await model
          .generateContent([
            Content.multi([
              TextPart(_prompt),
              InlineDataPart('image/jpeg', photo),
            ]),
          ])
          .timeout(const Duration(seconds: 90));
    } on QuotaExceeded {
      throw ScanError.busy;
    } on TimeoutException {
      throw ScanError.noInternet;
    } catch (error) {
      // the error text may hold form words, so it is never logged
      final text = '$error';
      if (error is SocketException ||
          text.contains('SocketException') ||
          text.contains('Failed host lookup')) {
        throw ScanError.noInternet;
      }
      throw ScanError.failed;
    }
    final form = jsonDecode(response.text ?? '{}') as Map<String, dynamic>;
    final fields = [
      for (final field in form['fields'] as List? ?? [])
        if (field is Map)
          {
            'printed': '${field['printed'] ?? ''}',
            'label': _texts(field['label']),
            'help': _texts(field['help']),
            'example': '${field['example'] ?? ''}',
            'kind': fieldKinds.contains(field['kind']) ? field['kind'] : 'text',
          },
    ];
    if (form['readable'] == false || fields.isEmpty) throw ScanError.notAForm;
    return {
      'title': _texts(form['title']),
      'purpose': _texts(form['purpose']),
      'fields': fields,
    };
  }
}

// Makes sure all three languages are there, using English for a missing one.
Map<String, dynamic> _texts(Object? value) {
  final texts = value is Map ? value : {};
  final en = '${texts['en'] ?? ''}';
  return {
    'ur': '${texts['ur'] ?? en}',
    'roman': '${texts['roman'] ?? en}',
    'en': en,
  };
}

final scannerProvider = Provider<Scanner>((ref) => Scanner());
