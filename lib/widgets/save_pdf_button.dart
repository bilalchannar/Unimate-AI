import 'package:flutter/material.dart';

import '../l10n/tr.dart';
import '../models/ai_material_model.dart';
import '../models/student_plan.dart';
import '../services/pdf_export.dart';
import '../services/plan_service.dart';
import '../theme/app_palette.dart';
import 'app_notice.dart';
import 'plan_prompt.dart';
import 'rich_content.dart';

/// Saves AI notes or an AI summary as a PDF, when the plan includes that.
class SavePdfButton extends StatefulWidget {
  const SavePdfButton({
    required this.result,
    required this.type,
    required this.isSummary,
    super.key,
  });

  final AiMaterialResult result;

  /// "Short" or "Detailed".
  final String type;
  final bool isSummary;

  @override
  State<SavePdfButton> createState() => _SavePdfButtonState();
}

class _SavePdfButtonState extends State<SavePdfButton> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tr('Save as PDF'),
    onPressed: _busy ? null : _save,
    icon: _busy
        ? const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : Icon(
            Icons.picture_as_pdf_outlined,
            color: AppPalette.of(context).primary,
          ),
  );

  Future<void> _save() async {
    setState(() => _busy = true);
    Object? problem;
    try {
      final plan = await const PlanService().load();
      if (plan != null && !plan.offer.savesPdf) {
        throw PlanLimitError(
          'Saving as a PDF is part of the Plus and Pro plans.',
        );
      }
      if (!mounted) return;
      final title = widget.result.documentTitle;
      final bytes = await PdfExport.build(
        context,
        title: title,
        blocks: widget.isSummary
            ? summaryPages(widget.result, widget.type)
            : notesPages(widget.result, widget.type),
      );
      final saved = await PdfExport.save(title, bytes);
      if (saved && mounted) showNotice(context, 'PDF saved.', success: true);
    } catch (error) {
      problem = error;
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (problem != null) {
      await showProblem(
        context,
        problem,
        'Could not save the PDF. Please try again.',
      );
    }
  }
}

final _paper = AppPalette.forBrightness(Brightness.light);

/// The notes in pieces that a page break may come between.
List<Widget> notesPages(AiMaterialResult result, String type) => [
  _title(tr('{title} notes', {'title': result.documentTitle}), result),
  for (final (index, topic)
      in (type == 'Short' ? result.shortNotes : result.detailedNotes)
          .indexed) ...[
    _heading('${index + 1}. ${topic.title}'),
    for (final point in topic.points) _point(point),
    for (final item in topic.definitions) _definition(item),
  ],
];

List<Widget> summaryPages(AiMaterialResult result, String type) => [
  _title(result.documentTitle, result),
  RichContent(
    type == 'Short' ? result.shortSummary : result.detailedSummary,
    style: _text,
  ),
  _heading(tr('Key points')),
  for (final point in result.keyPoints) _point(point),
  if (result.definitions.isNotEmpty) _heading(tr('Important definitions')),
  for (final item in result.definitions) _definition(item),
];

TextStyle get _text => TextStyle(color: _paper.text, fontSize: 14, height: 1.5);

Widget _title(String title, AiMaterialResult result) => Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    Text(
      title,
      style: TextStyle(
        color: _paper.primary,
        fontSize: 25,
        fontWeight: FontWeight.w700,
        height: 1.3,
      ),
    ),
    const SizedBox(height: 4),
    Text(
      trJoin([result.courseName, result.resourceName]),
      style: TextStyle(color: _paper.secondaryText, fontSize: 13),
    ),
    const SizedBox(height: 10),
    Divider(height: 1, color: _paper.border),
  ],
);

/// Lays a piece out in the direction of its own text.
Widget _directed(String text, Widget child) =>
    Directionality(textDirection: RichContent.directionOf(text), child: child);

Widget _heading(String text) => _directed(
  text,
  Padding(
    padding: const EdgeInsets.only(top: 10),
    child: RichContent(
      text,
      style: TextStyle(
        color: _paper.text,
        fontSize: 18,
        fontWeight: FontWeight.w700,
        height: 1.35,
      ),
    ),
  ),
);

Widget _point(String text) => _directed(
  text,
  Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Icon(Icons.circle, size: 6, color: _paper.primary),
      ),
      const SizedBox(width: 11),
      Expanded(child: RichContent(text, style: _text)),
    ],
  ),
);

Widget _definition(MaterialDefinition item) => _directed(
  item.definition,
  Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
    decoration: BoxDecoration(
      color: _paper.muted,
      borderRadius: BorderRadius.circular(9),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RichContent(
          item.term,
          style: _text.copyWith(
            color: _paper.primary,
            fontWeight: FontWeight.w700,
          ),
        ),
        RichContent(item.definition, style: _text),
      ],
    ),
  ),
);
