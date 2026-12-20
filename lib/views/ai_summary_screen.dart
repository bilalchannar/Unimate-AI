import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../controllers/ai_material_controller.dart';
import '../models/ai_material_model.dart';
import '../routes/app_routes.dart';
import '../theme/app_colors.dart';
import '../widgets/main_bottom_navigation.dart';

class AiSummaryScreen extends StatefulWidget {
  const AiSummaryScreen({required this.session, super.key});
  final MaterialSession? session;
  @override
  State<AiSummaryScreen> createState() => _AiSummaryScreenState();
}

class _AiSummaryScreenState extends State<AiSummaryScreen> {
  final _controller = AiMaterialController();
  String _type = 'Short';
  bool _working = false;
  bool _saved = false;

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
              child: const Text('Select a PDF to generate a summary'),
            ),
          ),
        ),
      );
    }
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
                      const Expanded(
                        child: Text('AI SUMMARY', style: _eyebrow),
                      ),
                      IconButton(
                        onPressed: _showOptions,
                        icon: const Icon(
                          Icons.more_horiz,
                          color: AppColors.secondaryText,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    result.documentTitle,
                    style: const TextStyle(
                      color: AppColors.primaryText,
                      fontSize: 25,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${result.courseName}  ·  PDF  ·  ${result.readingMinutes} min read',
                    style: const TextStyle(
                      color: AppColors.secondaryText,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _selector(),
                  const SizedBox(height: 21),
                  const Text(
                    'Key points',
                    style: TextStyle(
                      color: AppColors.primaryText,
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 9),
                  _pointsCard(result.keyPoints),
                  const SizedBox(height: 20),
                  const Text(
                    'Important definitions',
                    style: TextStyle(
                      color: AppColors.primaryText,
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 9),
                  _definitionsCard(result.definitions),
                  if (_working)
                    const Padding(
                      padding: EdgeInsets.all(12),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _working ? null : _generateNotes,
                      style: _actionStyle(),
                      child: const Text('Generate Notes'),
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
                      child: const Text('Generate MCQs'),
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

  Widget _pointsCard(List<String> points) => Container(
    padding: const EdgeInsets.all(14),
    decoration: _card(),
    child: Column(
      children: [
        Text(
          _type == 'Short'
              ? widget.session!.result.shortSummary
              : widget.session!.result.detailedSummary,
          style: const TextStyle(
            color: AppColors.secondaryText,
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
                    color: const Color(0xFFEEF2FF),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Text(
                    '${entry.key + 1}'.padLeft(2, '0'),
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    entry.value,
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
      ],
    ),
  );

  Widget _definitionsCard(List<MaterialDefinition> definitions) => Container(
    padding: const EdgeInsets.all(14),
    decoration: _card(),
    child: definitions.isEmpty
        ? const Text(
            'No definitions were identified in this document.',
            style: TextStyle(color: AppColors.secondaryText, fontSize: 11),
          )
        : Column(
            children: definitions
                .map(
                  (item) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.term,
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Text(
                            item.definition,
                            style: const TextStyle(
                              color: AppColors.secondaryText,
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
      if (mounted) _notice(error.toString());
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _showOptions() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(
                _saved ? Icons.bookmark : Icons.bookmark_outline,
                color: AppColors.primary,
              ),
              title: Text(_saved ? 'Saved summary' : 'Save summary'),
              onTap: () async {
                Navigator.pop(sheetContext);
                await _saveSummary();
              },
            ),
            ListTile(
              leading: const Icon(Icons.refresh, color: AppColors.primary),
              title: const Text('Regenerate summary'),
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
      _notice('Summary saved.');
    } catch (error) {
      if (mounted) _notice(error.toString());
    }
  }

  void _notice(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  ButtonStyle _actionStyle() => OutlinedButton.styleFrom(
    minimumSize: const Size.fromHeight(48),
    foregroundColor: AppColors.primary,
    side: const BorderSide(color: Color(0xFFDCE4F0)),
    backgroundColor: Colors.white,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
  );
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
