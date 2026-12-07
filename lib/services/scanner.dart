import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mlkit_document_scanner/google_mlkit_document_scanner.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

// Takes one photo of a form and reads its printed text on the phone.
// The photo is deleted straight after reading and never leaves the phone.
// shortcut: ML Kit reads Latin letters only, so Urdu labels are not read.
class Scanner {
  // Gives the lines of text, or null when the user cancels.
  Future<List<String>?> scan() async {
    final scanner = DocumentScanner(
      options: DocumentScannerOptions(
        documentFormats: {DocumentFormat.jpeg},
        mode: ScannerMode.full,
        pageLimit: 1,
        isGalleryImport: true,
      ),
    );
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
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
      final text = await recognizer.processImage(InputImage.fromFilePath(path));
      return [
        for (final block in text.blocks)
          for (final line in block.lines) line.text,
      ];
    } finally {
      if (path != null && File(path).existsSync()) File(path).deleteSync();
      await recognizer.close();
      await scanner.close();
    }
  }
}

final scannerProvider = Provider<Scanner>((ref) => Scanner());

// English words printed next to each box, most specific box first, so
// "Father's Name" goes to the father box and not the name box.
const fieldKeywords = <String, List<String>>{
  'father': ['father', 'husband', 'guardian', 's/o', 'd/o', 'w/o'],
  'cnic': ['cnic', 'nic', 'identity card', 'id card'],
  'reference': ['reference', 'ref', 'consumer', 'account'],
  'mobile': ['mobile', 'cell', 'phone', 'contact'],
  'address': ['address'],
  'signature': ['signature', 'thumb'],
  'date': ['date'],
  'name': ['name', 'applicant'],
};

// Gives the boxes found in the lines, in the order they are on the form.
List<String> matchFields(List<String> lines) {
  final found = <String>[];
  for (final line in lines) {
    final lower = line.toLowerCase();
    for (final entry in fieldKeywords.entries) {
      final hit = entry.value.any(
        (word) =>
            RegExp('(^|[^a-z])${RegExp.escape(word)}([^a-z]|\$)')
                .hasMatch(lower),
      );
      if (hit) {
        if (!found.contains(entry.key)) found.add(entry.key);
        break;
      }
    }
  }
  return found;
}
