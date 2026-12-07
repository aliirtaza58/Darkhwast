import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_native_html_to_pdf/flutter_native_html_to_pdf.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:printing/printing.dart';

import '../letter.dart';

// Makes the letter PDF on the phone with Android WebView, so it works offline.
class PdfMaker {
  String? _font;

  Future<Uint8List?> make(List<LetterPart> parts) async {
    _font ??= base64Encode(
      (await rootBundle.load('assets/fonts/NotoNastaliqUrdu-Regular.ttf'))
          .buffer
          .asUint8List(),
    );
    return HtmlToPdfConverter().convertHtmlToPdfBytes(
      html: letterHtml(parts, _font!),
      pageSize: PdfPageSize.a4,
    );
  }

  // Opens the Android print screen, where "Save as PDF" puts it in Downloads.
  Future<void> save(Uint8List bytes) =>
      Printing.layoutPdf(onLayout: (_) async => bytes, name: 'Darkhwast');

  Future<void> share(Uint8List bytes) =>
      Printing.sharePdf(bytes: bytes, filename: 'Darkhwast.pdf');
}

final pdfProvider = Provider<PdfMaker>((ref) => PdfMaker());
