import 'dart:math';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../theme/app_theme.dart';

/// Turns [blocks] into an A4 PDF, one below the other.
///
/// Each block is drawn by the app and put on the page as a picture. The PDF
/// package itself can neither join Urdu letters nor lay out LaTeX, and this way
/// both look as they do on screen.
class PdfExport {
  static const _width = 560.0;
  static const _sharpness = 2.0;
  static const _margin = 36.0;
  static const _gap = 9.0;

  static Future<Uint8List> build(
    BuildContext context, {
    required String title,
    required List<Widget> blocks,
  }) async {
    final keys = [for (final _ in blocks) GlobalKey()];
    final overlay = Overlay.of(context, rootOverlay: true);
    final direction = Directionality.of(context);
    // Laid out far beside the screen, always in the light colours of paper.
    final entry = OverlayEntry(
      builder: (context) => Positioned(
        left: -_width * 4,
        top: 0,
        width: _width,
        child: IgnorePointer(
          child: ExcludeSemantics(
            child: MediaQuery.withNoTextScaling(
              child: Theme(
                data: AppTheme.light,
                child: Directionality(
                  textDirection: direction,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final (index, block) in blocks.indexed)
                        RepaintBoundary(
                          key: keys[index],
                          child: Material(color: Colors.white, child: block),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    overlay.insert(entry);
    final document = pw.Document(title: title, creator: 'UniMate');
    try {
      await WidgetsBinding.instance.endOfFrame;
      // Formulas and letters of another script can need a second frame.
      await WidgetsBinding.instance.endOfFrame;
      const page = PdfPageFormat.a4;
      final scale = (page.width - 2 * _margin) / _width;
      final room = (page.height - 2 * _margin - 16) / scale;
      var pictures = <pw.Widget>[];
      var used = 0.0;
      final pages = <List<pw.Widget>>[];
      void turn() {
        if (pictures.isNotEmpty) pages.add(pictures);
        pictures = [];
        used = 0;
      }

      for (final key in keys) {
        final box =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final height = box.size.height;
        if (height == 0) continue;
        if (used > 0 && used + height > room) turn();
        // A very long block gets fewer pixels, or the phone could not hold it.
        final sharpness = min(_sharpness, 8000 / height);
        final image = await box.toImage(pixelRatio: sharpness);
        try {
          // A block longer than a page goes on over the next ones.
          for (var top = 0.0; top < height; top += room) {
            final part = min(room, height - top);
            pictures.add(await _picture(image, top, part, sharpness, scale));
            used += part + _gap;
            if (top + room < height) turn();
          }
        } finally {
          image.dispose();
        }
      }
      turn();
      for (final (index, content) in pages.indexed) {
        document.addPage(
          pw.Page(
            pageFormat: page,
            margin: const pw.EdgeInsets.all(_margin),
            build: (_) => pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                ...content,
                pw.Spacer(),
                pw.Align(
                  alignment: pw.Alignment.centerRight,
                  child: pw.Text(
                    'UniMate  ${index + 1} / ${pages.length}',
                    style: const pw.TextStyle(
                      fontSize: 8,
                      color: PdfColors.grey600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }
    } finally {
      entry.remove();
    }
    return document.save();
  }

  /// The part of [whole] that starts at [top], as a picture for the page.
  static Future<pw.Widget> _picture(
    ui.Image whole,
    double top,
    double height,
    double sharpness,
    double scale,
  ) async {
    final width = whole.width;
    final rows = max(1, (height * sharpness).round());
    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawImage(whole, Offset(0, -top * sharpness), Paint());
    final drawing = recorder.endRecording();
    final part = await drawing.toImage(width, rows);
    drawing.dispose();
    try {
      final pixels = await part.toByteData(format: ui.ImageByteFormat.rawRgba);
      return pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: _gap),
        child: pw.Image(
          pw.RawImage(
            bytes: pixels!.buffer.asUint8List(),
            width: width,
            height: rows,
          ),
          width: _width * scale,
          height: height * scale,
        ),
      );
    } finally {
      part.dispose();
    }
  }

  /// Lets the student choose where to keep the PDF. False when they cancel.
  static Future<bool> save(String title, Uint8List bytes) async {
    final name = title
        .replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1f]+'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    final short = name.length > 60 ? name.substring(0, 60).trim() : name;
    final saved = await FilePicker.saveFile(
      fileName: '${short.isEmpty ? 'UniMate' : short}.pdf',
      bytes: bytes,
      mimeType: 'application/pdf',
    );
    // A browser downloads the file by itself and has nothing to report.
    return saved != null || kIsWeb;
  }
}
