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

class AiNotesScreen extends StatefulWidget {
  const AiNotesScreen({required this.session, super.key});
  final MaterialSession? session;
  @override
  State<AiNotesScreen> createState() => _AiNotesScreenState();
}

class _AiNotesScreenState extends State<AiNotesScreen> {
  AppPalette get _colors => AppPalette.of(context);
  final _controller = AiMaterialController();
  late String _type = widget.session?.savedType ?? 'Detailed';
  late bool _saved = _reopened;
  bool _saving = false;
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
                  onPressed: () =>
                      context.go('${AppRoutes.aiMaterialGenerator}?mode=notes'),
                  child: Text(tr('Select a PDF to generate notes')),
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
    final topics = _type == 'Short' ? result.shortNotes : result.detailedNotes;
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
                      Expanded(child: Text(tr('AI NOTES'), style: _eyebrow)),
                      OutlinedButton.icon(
                        onPressed: _saving || _saved ? null : _save,
                        icon: Icon(
                          _saved ? Icons.bookmark : Icons.bookmark_border,
                          size: 17,
                        ),
                        label: Text(_saved ? tr('Saved') : tr('Save')),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _colors.primary,
                          backgroundColor: _colors.surface,
                          side: BorderSide(color: _colors.border),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    tr('{title} notes', {'title': result.documentTitle}),
                    style: TextStyle(
                      color: _colors.text,
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    trJoin([result.courseName, result.resourceName]),
                    style: TextStyle(
                      color: _colors.secondaryText,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_reopened)
                    Text(
                      tr('$_type notes'),
                      style: TextStyle(color: _colors.primary, fontSize: 12),
                    )
                  else
                    _selector(),
                  const SizedBox(height: 20),
                  Text(
                    tr('TOPIC-WISE NOTES'),
                    style: TextStyle(
                      color: _colors.secondaryText,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 9),
                  if (topics.isEmpty)
                    _empty(tr('No notes were returned for this view.'))
                  else
                    ...topics.asMap().entries.map(
                      (entry) => _topicCard(entry.key, entry.value),
                    ),
                ],
              ),
            ),
            if (!_reopened)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
                child: SizedBox(
                  width: double.infinity,
                  height: 49,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: AppColors.signatureGradient,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ElevatedButton.icon(
                      onPressed: _saving ? null : _save,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                      ),
                      icon: Icon(
                        _saved ? Icons.check : Icons.bookmark_border,
                        color: Colors.white,
                        size: 18,
                      ),
                      label: Text(
                        _saving
                            ? tr('Saving…')
                            : _saved
                            ? tr('Notes saved')
                            : tr('Save notes'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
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

  Widget _topicCard(int index, MaterialTopicNotes topic) => Container(
    margin: const EdgeInsets.only(bottom: 11),
    padding: const EdgeInsets.all(14),
    decoration: _card(),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: index.isEven
                    ? _colors.tint
                    : _colors.pick(0xFFE8FCFE, 0xFF12313B),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Text(
                '${index + 1}'.padLeft(2, '0'),
                style: TextStyle(
                  color: index.isEven ? _colors.primary : AppColors.accent,
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: RichContent(
                topic.title,
                style: TextStyle(
                  color: _colors.text,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ...topic.points.map(
          (point) => Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: EdgeInsets.only(top: 5),
                  child: Icon(Icons.circle, size: 5, color: _colors.primary),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: RichContent(
                    point,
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
        ...topic.definitions.map(
          (definition) => Container(
            margin: const EdgeInsets.only(top: 3),
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: _colors.muted,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text.rich(
              textDirection: RichContent.directionOf(definition.definition),
              TextSpan(
                children: [
                  ...RichContent.spans(
                    '${definition.term}  ',
                    TextStyle(
                      color: _colors.primary,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  ...RichContent.spans(
                    definition.definition,
                    TextStyle(color: _colors.secondaryText, fontSize: 11),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _empty(String text) => Container(
    padding: const EdgeInsets.all(20),
    decoration: _card(),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: TextStyle(color: _colors.secondaryText, fontSize: 12),
    ),
  );
  Future<void> _save() async {
    final result = widget.session?.result;
    if (result == null || _saved) return;
    setState(() => _saving = true);
    try {
      await _controller.saveNotes(result, _type);
      if (!mounted) return;
      setState(() {
        _saved = true;
        _saving = false;
      });
      _notice('Notes saved. Find them in AI Tutor under Saved.', success: true);
    } catch (error) {
      if (mounted) {
        setState(() => _saving = false);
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
