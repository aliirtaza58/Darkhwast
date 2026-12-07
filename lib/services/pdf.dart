import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_native_html_to_pdf/flutter_native_html_to_pdf.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:printing/printing.dart';

import '../filled_form.dart';
import '../letter.dart';

// Makes the letter and form PDFs on the phone with Android WebView, so it works offline.
class PdfMaker {
  String? _font;

  Future<Uint8List?> make(List<LetterPart> parts) async =>
      _convert(letterHtml(parts, await _loadFont()));

  // The digital copy of a scanned form with the user's answers in place.
  Future<Uint8List?> makeForm(
    Map<String, dynamic> form,
    Map<int, String> answers,
  ) async => _convert(filledFormHtml(form, answers, await _loadFont()));

  Future<String> _loadFont() async => _font ??= base64Encode(
    (await rootBundle.load('assets/fonts/NotoNastaliqUrdu-Regular.ttf')).buffer
        .asUint8List(),
  );

  Future<Uint8List?> _convert(String html) => HtmlToPdfConverter()
      .convertHtmlToPdfBytes(html: html, pageSize: PdfPageSize.a4);

  // Opens the Android print screen, where "Save as PDF" puts it in Downloads.
  Future<void> save(Uint8List bytes) =>
      Printing.layoutPdf(onLayout: (_) async => bytes, name: 'Darkhwast');

  Future<void> share(Uint8List bytes) =>
      Printing.sharePdf(bytes: bytes, filename: 'Darkhwast.pdf');
}

final pdfProvider = Provider<PdfMaker>((ref) => PdfMaker());
