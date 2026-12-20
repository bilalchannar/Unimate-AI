import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../controllers/ai_material_controller.dart';
import '../models/ai_material_model.dart';
import '../routes/app_routes.dart';
import '../theme/app_colors.dart';
import '../widgets/main_bottom_navigation.dart';

class AiNotesScreen extends StatefulWidget {
  const AiNotesScreen({required this.session, super.key});
  final MaterialSession? session;
  @override
  State<AiNotesScreen> createState() => _AiNotesScreenState();
}

class _AiNotesScreenState extends State<AiNotesScreen> {
  final _controller = AiMaterialController();
  String _type = 'Detailed';
  bool _saved = false;
  bool _saving = false;

  @override
  Widget build(BuildContext context) {
    final session = widget.session;
    final result = session?.result;
    if (result == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Center(
            child: TextButton(
              onPressed: () => context.go(AppRoutes.aiMaterialGenerator),
              child: const Text('Select a PDF to generate notes'),
            ),
          ),
        ),
      );
    }
    final topics = _type == 'Short' ? result.shortNotes : result.detailedNotes;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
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
                        onPressed: () => context.pop(),
                        icon: const Icon(Icons.arrow_back),
                      ),
                      const Expanded(child: Text('AI NOTES', style: _eyebrow)),
                      OutlinedButton.icon(
                        onPressed: _saving ? null : _save,
                        icon: Icon(
                          _saved ? Icons.bookmark : Icons.bookmark_border,
                          size: 17,
                        ),
                        label: Text(_saved ? 'Saved' : 'Save'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          backgroundColor: Colors.white,
                          side: const BorderSide(color: Color(0xFFDCE4F0)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${result.documentTitle} notes',
                    style: const TextStyle(
                      color: AppColors.primaryText,
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${result.courseName}  ·  ${result.resourceName}',
                    style: const TextStyle(
                      color: AppColors.secondaryText,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _selector(),
                  const SizedBox(height: 20),
                  const Text(
                    'TOPIC-WISE NOTES',
                    style: TextStyle(
                      color: AppColors.secondaryText,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 9),
                  if (topics.isEmpty)
                    _empty('No notes were returned for this view.')
                  else
                    ...topics.asMap().entries.map(
                      (entry) => _topicCard(entry.key, entry.value),
                    ),
                ],
              ),
            ),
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
                          ? 'Saving…'
                          : _saved
                          ? 'Notes saved'
                          : 'Save notes',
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
      color: const Color(0xFFF0F4F8),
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
                color: selected ? Colors.white : Colors.transparent,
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
                value,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: selected ? AppColors.primary : AppColors.secondaryText,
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
                    ? const Color(0xFFEEF2FF)
                    : const Color(0xFFE8FCFE),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Text(
                '${index + 1}'.padLeft(2, '0'),
                style: TextStyle(
                  color: index.isEven ? AppColors.primary : AppColors.accent,
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                topic.title,
                style: const TextStyle(
                  color: AppColors.primaryText,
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
                const Padding(
                  padding: EdgeInsets.only(top: 5),
                  child: Icon(Icons.circle, size: 5, color: AppColors.primary),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    point,
                    style: const TextStyle(
                      color: AppColors.primaryText,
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
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(10),
            ),
            child: RichText(
              text: TextSpan(
                style: const TextStyle(fontFamily: 'Inter', fontSize: 11),
                children: [
                  TextSpan(
                    text: '${definition.term}  ',
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  TextSpan(
                    text: definition.definition,
                    style: const TextStyle(color: AppColors.secondaryText),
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
      style: const TextStyle(color: AppColors.secondaryText, fontSize: 12),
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
      _notice('Notes saved.');
    } catch (error) {
      if (mounted) {
        setState(() => _saving = false);
        _notice(error.toString());
      }
    }
  }

  void _notice(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  BoxDecoration _card() => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(16),
    border: Border.all(color: const Color(0xFFDCE4F0)),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withValues(alpha: .035),
        blurRadius: 10,
        offset: const Offset(0, 3),
      ),
    ],
  );
}

const _eyebrow = TextStyle(
  color: AppColors.primary,
  fontSize: 10,
  fontWeight: FontWeight.w800,
);
