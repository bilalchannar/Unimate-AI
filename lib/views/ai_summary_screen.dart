import '../l10n/tr.dart';
import '../widgets/app_notice.dart';
import '../widgets/unimate_logo.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../controllers/ai_material_controller.dart';
import '../models/ai_material_model.dart';
import '../routes/app_routes.dart';
import '../theme/app_colors.dart';
import '../theme/app_palette.dart';
import '../widgets/main_bottom_navigation.dart';
import '../widgets/rich_content.dart';

class AiSummaryScreen extends StatefulWidget {
  const AiSummaryScreen({required this.session, super.key});
  final MaterialSession? session;
  @override
  State<AiSummaryScreen> createState() => _AiSummaryScreenState();
}

class _AiSummaryScreenState extends State<AiSummaryScreen> {
  AppPalette get _colors => AppPalette.of(context);
  final _controller = AiMaterialController();
  late String _type = widget.session?.savedType ?? 'Short';
  bool _working = false;
  bool _saved = false;
  bool get _reopened => widget.session?.savedType != null;

  @override
  Widget build(BuildContext context) {
    final session = widget.session;
    final result = session?.result;
    if (result == null) {
      return Scaffold(
        backgroundColor: _colors.background,
        body: BrandedArea(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextButton(
                  onPressed: () => context.go(
                    '${AppRoutes.aiMaterialGenerator}?mode=summary',
                  ),
                  child: Text(tr('Select a PDF to generate a summary')),
                ),
                TextButton(
                  onPressed: () => context.go(AppRoutes.savedMaterials),
                  child: Text(tr('Open saved notes and summaries')),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return Scaffold(
      backgroundColor: _colors.background,
      body: BrandedArea(
        bottom: false,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 18),
                children: [
                  Row(
                    children: [
                      IconButton(
                        tooltip: tr('Back'),
                        onPressed: () => context.pop(),
                        icon: const Icon(Icons.arrow_back),
                      ),
                      Expanded(child: Text(tr('AI SUMMARY'), style: _eyebrow)),
                      if (!_reopened)
                        IconButton(
                          tooltip: tr('Summary options'),
                          onPressed: _showOptions,
                          icon: Icon(
                            Icons.more_horiz,
                            color: _colors.secondaryText,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    result.documentTitle,
                    style: TextStyle(
                      color: _colors.text,
                      fontSize: 25,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _reopened
                        ? trJoin([result.courseName, result.resourceName])
                        : trJoin([
                            result.courseName,
                            'PDF',
                            tr('{n} min read', {'n': result.readingMinutes}),
                          ]),
                    style: TextStyle(
                      color: _colors.secondaryText,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_reopened)
                    Text(
                      tr('$_type summary'),
                      style: TextStyle(color: _colors.primary, fontSize: 12),
                    )
                  else
                    _selector(),
                  const SizedBox(height: 21),
                  Text(
                    tr('Key points'),
                    style: TextStyle(
                      color: _colors.text,
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 9),
                  _pointsCard(result.keyPoints),
                  const SizedBox(height: 20),
                  Text(
                    tr('Important definitions'),
                    style: TextStyle(
                      color: _colors.text,
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 9),
                  _definitionsCard(result.definitions),
                  if (_working)
                    Padding(
                      padding: EdgeInsets.all(12),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: _colors.primary,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (!_reopened)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _working ? null : _generateNotes,
                        style: _actionStyle(),
                        child: Text(tr('Generate Notes')),
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _working
                            ? null
                            : () => context.push(
                                AppRoutes.aiMaterialGenerator,
                                extra: session,
                              ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          minimumSize: const Size.fromHeight(48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(tr('Generate MCQs')),
                      ),
                    ),
                  ],
                ),
              ),
            const MainBottomNavigation(selectedIndex: 3),
          ],
        ),
      ),
    );
  }

  Widget _selector() => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: _colors.muted,
      borderRadius: BorderRadius.circular(13),
    ),
    child: Row(
      children: ['Short', 'Detailed'].map((value) {
        final selected = _type == value;
        return Expanded(
          child: InkWell(
            onTap: () => setState(() {
              _type = value;
              _saved = false;
            }),
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: selected ? _colors.surface : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: .04),
                          blurRadius: 5,
                        ),
                      ]
                    : null,
              ),
              child: Text(
                tr(value),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: selected ? _colors.primary : _colors.secondaryText,
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
          ),
        );
      }).toList(),
    ),
  );

  Widget _pointsCard(List<String> points) => Container(
    padding: const EdgeInsets.all(14),
    decoration: _card(),
    child: Column(
      children: [
        RichContent(
          _type == 'Short'
              ? widget.session!.result.shortSummary
              : widget.session!.result.detailedSummary,
          style: TextStyle(
            color: _colors.secondaryText,
            fontSize: 11,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 8),
        ...points.asMap().entries.map(
          (entry) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _colors.tint,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Text(
                    '${entry.key + 1}'.padLeft(2, '0'),
                    style: TextStyle(
                      color: _colors.primary,
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: RichContent(
                    entry.value,
                    style: TextStyle(
                      color: _colors.text,
                      fontSize: 12,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  Widget _definitionsCard(List<MaterialDefinition> definitions) => Container(
    padding: const EdgeInsets.all(14),
    decoration: _card(),
    child: definitions.isEmpty
        ? Text(
            tr('No definitions were identified in this document.'),
            style: TextStyle(color: _colors.secondaryText, fontSize: 11),
          )
        : Column(
            children: definitions
                .map(
                  (item) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        RichContent(
                          item.term,
                          style: TextStyle(
                            color: _colors.primary,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: RichContent(
                            item.definition,
                            style: TextStyle(
                              color: _colors.secondaryText,
                              fontSize: 11,
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
                .toList(),
          ),
  );

  Future<void> _generateNotes() async {
    final session = widget.session!;
    setState(() => _working = true);
    try {
      final result = await _controller.generate(
        filePath: session.filePath,
        fileName: session.result.resourceName,
        courseId: session.result.courseId,
        courseName: session.result.courseName,
        mode: 'notes',
      );
      if (!mounted || result == null) return;
      context.push(
        AppRoutes.aiNotes,
        extra: MaterialSession(result: result, filePath: session.filePath),
      );
    } catch (error) {
      if (mounted) {
        _notice(
          error is StateError
              ? error.message
              : 'Could not generate notes. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _showOptions() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: _colors.surface,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(
                _saved ? Icons.bookmark : Icons.bookmark_outline,
                color: _colors.primary,
              ),
              title: Text(_saved ? tr('Saved summary') : tr('Save summary')),
              onTap: () async {
                Navigator.pop(sheetContext);
                await _saveSummary();
              },
            ),
            ListTile(
              leading: Icon(Icons.refresh, color: _colors.primary),
              title: Text(tr('Regenerate summary')),
              onTap: () {
                Navigator.pop(sheetContext);
                context.go(
                  AppRoutes.aiMaterialGenerator,
                  extra: widget.session,
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveSummary() async {
    if (_saved) return;
    try {
      await _controller.saveSummary(widget.session!.result, _type);
      if (!mounted) return;
      setState(() => _saved = true);
      _notice('Summary saved. Find it in AI Tutor under Saved.', success: true);
    } catch (error) {
      if (mounted) {
        _notice(
          error is StateError
              ? error.message
              : 'Could not save your study material. Please try again.',
        );
      }
    }
  }

  void _notice(String text, {bool success = false}) =>
      showNotice(context, text, success: success);
  ButtonStyle _actionStyle() => OutlinedButton.styleFrom(
    minimumSize: const Size.fromHeight(48),
    foregroundColor: _colors.primary,
    side: BorderSide(color: _colors.border),
    backgroundColor: _colors.surface,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
  );
  BoxDecoration _card() => BoxDecoration(
    color: _colors.surface,
    borderRadius: BorderRadius.circular(16),
    border: Border.all(color: _colors.border),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withValues(alpha: .035),
        blurRadius: 10,
        offset: const Offset(0, 3),
      ),
    ],
  );

  TextStyle get _eyebrow => TextStyle(
    color: _colors.primary,
    fontSize: 10,
    fontWeight: FontWeight.w800,
  );
}
