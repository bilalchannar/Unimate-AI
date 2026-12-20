import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../controllers/ai_material_controller.dart';
import '../controllers/courses_controller.dart';
import '../models/ai_material_model.dart';
import '../models/course_model.dart';
import '../routes/app_routes.dart';
import '../services/resource_service.dart';
import '../theme/app_colors.dart';
import '../widgets/main_bottom_navigation.dart';

class AiMaterialGeneratorScreen extends StatefulWidget {
  const AiMaterialGeneratorScreen({
    this.courseId,
    this.resourceId,
    this.initialMode,
    this.session,
    super.key,
  });
  final String? courseId;
  final String? resourceId;
  final String? initialMode;
  final MaterialSession? session;

  @override
  State<AiMaterialGeneratorScreen> createState() =>
      _AiMaterialGeneratorScreenState();
}

class _AiMaterialGeneratorScreenState extends State<AiMaterialGeneratorScreen> {
  static const _pickResource = '__pick_pdf__';
  final _coursesController = CoursesController();
  final _materialController = AiMaterialController();
  final _count = ValueNotifier<double>(10);
  List<CourseModel> _courses = [];
  CourseModel? _course;
  String? _filePath;
  String? _resourceId;
  String? _fileName;
  String _difficulty = 'Medium';
  bool _loading = true;
  bool _generating = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _count.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    await _coursesController.load();
    _courses = _coursesController.courses;
    if (widget.session != null) {
      _course = _courses
          .where((course) => course.courseId == widget.session!.result.courseId)
          .firstOrNull;
      _filePath = widget.session!.filePath;
      _fileName = widget.session!.result.resourceName;
    } else if (_courses.isNotEmpty) {
      _course =
          _courses
              .where((course) => course.courseId == widget.courseId)
              .firstOrNull ??
          _courses.first;
    }
    if (widget.resourceId != null) {
      try {
        final resources = await ResourceService().getResources();
        final resource = resources
            .where((item) => item.resourceId == widget.resourceId)
            .firstOrNull;
        if (resource == null) {
          _loadError = 'This resource is no longer available.';
        } else {
          final file = await ResourceService().downloadToFile(resource);
          _course = _courses
              .where((item) => item.courseId == resource.courseId)
              .firstOrNull;
          _filePath = file.path;
          _resourceId = resource.resourceId;
          _fileName = resource.fileName;
        }
      } catch (_) {
        _loadError =
            'Could not download this PDF. Check your Firebase Storage access.';
      }
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.background,
    body: SafeArea(
      bottom: false,
      child: Column(
        children: [
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(24, 12, 24, 18),
                    children: [
                      Row(
                        children: [
                          IconButton(
                            onPressed: () => context.pop(),
                            icon: const Icon(Icons.arrow_back),
                          ),
                          const Text('AI TUTOR', style: _eyebrow),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.initialMode == 'summary'
                            ? 'Create an AI summary'
                            : widget.initialMode == 'notes'
                            ? 'Create AI notes'
                            : 'Create a practice quiz',
                        style: _title,
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Turn your resources into a smarter study session.',
                        style: _subtitle,
                      ),
                      const SizedBox(height: 24),
                      if (_loadError != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(
                            _loadError!,
                            style: const TextStyle(color: AppColors.error),
                          ),
                        ),
                      const Text(
                        'SELECT MATERIAL',
                        style: TextStyle(
                          color: AppColors.secondaryText,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 9),
                      _courseSelector(),
                      const SizedBox(height: 10),
                      _resourceSelector(),
                      const SizedBox(height: 20),
                      _questionCountCard(),
                      const SizedBox(height: 14),
                      _difficultyCard(),
                      const SizedBox(height: 26),
                      _generateButton(
                        widget.initialMode ?? 'mcq',
                        widget.initialMode == 'summary'
                            ? 'Generate summary'
                            : widget.initialMode == 'notes'
                            ? 'Generate notes'
                            : 'Generate MCQs',
                      ),
                      const SizedBox(height: 7),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          TextButton(
                            onPressed: _generating
                                ? null
                                : () => _generate('summary'),
                            child: const Text('Generate summary'),
                          ),
                          TextButton(
                            onPressed: _generating
                                ? null
                                : () => _generate('notes'),
                            child: const Text('Generate notes'),
                          ),
                        ],
                      ),
                      Center(
                        child: Text(
                          _fileName == null
                              ? 'AI-generated content requires a PDF and secure AI backend'
                              : 'PDF selected · backend processes its content',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.secondaryText,
                            fontSize: 10,
                          ),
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

  Widget _courseSelector() => Container(
    padding: const EdgeInsets.fromLTRB(12, 7, 12, 7),
    decoration: _fieldDecoration(),
    child: Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: const Color(0xFFEEF2FF),
            borderRadius: BorderRadius.circular(11),
          ),
          child: const Icon(
            Icons.menu_book_outlined,
            color: AppColors.primary,
            size: 20,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Course',
                style: TextStyle(color: AppColors.secondaryText, fontSize: 10),
              ),
              DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  isExpanded: true,
                  value: _course?.courseId,
                  hint: const Text('Select a course'),
                  items: _courses
                      .map(
                        (course) => DropdownMenuItem(
                          value: course.courseId,
                          child: Text(
                            '${course.courseName} · ${course.courseCode}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.primaryText,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (id) {
                    setState(() {
                      _course = _courses
                          .where((course) => course.courseId == id)
                          .firstOrNull;
                      if (widget.session == null) {
                        _resourceId = null;
                        _fileName = null;
                        _filePath = null;
                      }
                    });
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 4),
      ],
    ),
  );

  Widget _resourceSelector() => Container(
    padding: const EdgeInsets.fromLTRB(12, 7, 12, 7),
    decoration: _fieldDecoration(),
    child: Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: const Color(0xFFF5F0FF),
            borderRadius: BorderRadius.circular(11),
          ),
          child: const Icon(
            Icons.description_outlined,
            color: AppColors.secondary,
            size: 20,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Resource',
                style: TextStyle(color: AppColors.secondaryText, fontSize: 10),
              ),
              DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  isExpanded: true,
                  value: _filePath ?? _pickResource,
                  items: [
                    DropdownMenuItem(
                      value: _pickResource,
                      child: Text(
                        _fileName ?? 'Choose a PDF from device',
                        style: const TextStyle(
                          color: AppColors.primaryText,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (_filePath != null)
                      DropdownMenuItem(
                        value: _filePath,
                        child: Text(
                          _fileName ?? 'Selected PDF',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.primaryText,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                  onChanged: (value) {
                    if (value == _pickResource) _pickPdf();
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 4),
      ],
    ),
  );

  Widget _questionCountCard() => Container(
    padding: const EdgeInsets.fromLTRB(16, 13, 16, 11),
    decoration: _cardDecoration(),
    child: Column(
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Number of questions',
                style: TextStyle(
                  color: AppColors.primaryText,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            ValueListenableBuilder<double>(
              valueListenable: _count,
              builder: (context, value, _) => Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFEEF2FF),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Text(
                  '${value.round()}',
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
        Slider(
          value: _count.value,
          min: 5,
          max: 20,
          divisions: 15,
          activeColor: AppColors.primary,
          onChanged: (value) => _count.value = value,
        ),
        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('5', style: _scaleText),
            Text('15', style: _scaleText),
            Text('20', style: _scaleText),
          ],
        ),
      ],
    ),
  );

  Widget _difficultyCard() => Container(
    padding: const EdgeInsets.all(14),
    decoration: _cardDecoration(),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Difficulty',
          style: TextStyle(
            color: AppColors.primaryText,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 3),
        const Text(
          'Choose your challenge',
          style: TextStyle(color: AppColors.secondaryText, fontSize: 11),
        ),
        const SizedBox(height: 11),
        Row(
          children: ['Easy', 'Medium', 'Hard'].map((value) {
            final selected = _difficulty == value;
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.only(right: 7),
                child: OutlinedButton(
                  onPressed: () => setState(() => _difficulty = value),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 34),
                    padding: EdgeInsets.zero,
                    foregroundColor: selected
                        ? AppColors.primary
                        : AppColors.secondaryText,
                    backgroundColor: selected
                        ? const Color(0xFFEEF2FF)
                        : Colors.white,
                    side: BorderSide(
                      color: selected
                          ? AppColors.primary
                          : const Color(0xFFDCE4F0),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(value, style: const TextStyle(fontSize: 11)),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    ),
  );

  Widget _generateButton(String mode, String label) => SizedBox(
    height: 50,
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: AppColors.signatureGradient,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ElevatedButton.icon(
        onPressed: _generating ? null : () => _generate(mode),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          disabledBackgroundColor: Colors.transparent,
        ),
        icon: _generating
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Icon(Icons.auto_awesome, size: 17, color: Colors.white),
        label: Text(
          _generating ? 'Processing PDF…' : label,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    ),
  );

  Future<void> _pickPdf() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf'],
    );
    if (!mounted || result.isEmpty) return;
    final file = result.first;
    final size = await file.length();
    if (file.extension?.toLowerCase() != 'pdf' ||
        size == null ||
        size == 0 ||
        size > 10 * 1024 * 1024 ||
        file.path == null) {
      _notice(
        size != null && size > 10 * 1024 * 1024
            ? 'PDF must be smaller than 10 MB.'
            : 'Select a readable PDF stored on this device.',
      );
      return;
    }
    setState(() {
      _filePath = file.path;
      _resourceId = null;
      _fileName = file.name;
    });
  }

  Future<void> _generate(String mode) async {
    final course = _course;
    if (course == null) {
      _notice('Select a course first.');
      return;
    }
    if (_filePath == null || _fileName == null) {
      _notice('Select a PDF resource first.');
      return;
    }
    setState(() => _generating = true);
    try {
      final result = await _materialController.generate(
        filePath: _filePath!,
        fileName: _fileName!,
        courseId: course.courseId,
        courseName: course.courseName,
        mode: mode,
        resourceId: _resourceId,
        questionCount: _count.value.round(),
        difficulty: _difficulty,
      );
      if (!mounted || result == null) return;
      if (mode == 'mcq') {
        if (result.quizId == null) {
          throw const FormatException('No quiz was returned.');
        }
        context.go(
          '${AppRoutes.quiz}?id=${Uri.encodeComponent(result.quizId!)}',
        );
      } else {
        final session = MaterialSession(result: result, filePath: _filePath!);
        context.push(
          mode == 'summary' ? AppRoutes.aiSummary : AppRoutes.aiNotes,
          extra: session,
        );
      }
    } catch (error) {
      if (mounted) _notice(error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  void _notice(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
  BoxDecoration _fieldDecoration() => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(13),
    border: Border.all(color: const Color(0xFFDCE4F0)),
  );
  BoxDecoration _cardDecoration() => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(16),
    border: Border.all(color: const Color(0xFFDCE4F0)),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withValues(alpha: .035),
        blurRadius: 12,
        offset: const Offset(0, 4),
      ),
    ],
  );
}

const _eyebrow = TextStyle(
  color: AppColors.primary,
  fontSize: 10,
  fontWeight: FontWeight.w800,
);
const _title = TextStyle(
  color: AppColors.primaryText,
  fontSize: 25,
  fontWeight: FontWeight.w700,
);
const _subtitle = TextStyle(color: AppColors.secondaryText, fontSize: 13);
const _scaleText = TextStyle(color: AppColors.secondaryText, fontSize: 10);
