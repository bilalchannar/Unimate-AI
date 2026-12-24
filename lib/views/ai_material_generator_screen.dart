import 'package:flutter/foundation.dart';

import '../l10n/tr.dart';
import '../widgets/app_notice.dart';
import '../widgets/unimate_logo.dart';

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
import '../theme/app_palette.dart';
import '../widgets/main_bottom_navigation.dart';
import '../widgets/name_text.dart';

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
  AppPalette get _colors => AppPalette.of(context);
  static const _pickResource = '__pick_pdf__';
  final _coursesController = CoursesController();
  final _materialController = AiMaterialController();
  final _count = ValueNotifier<double>(10);
  List<CourseModel> _courses = [];
  CourseModel? _course;
  String? _filePath;
  String? _resourceId;
  String? _topic;
  String? _fileName;
  String _difficulty = 'Medium';
  bool _loading = true;
  bool _generating = false;
  String? _loadError;

  String get _mainMode => switch (widget.initialMode) {
    'summary' || 'notes' => widget.initialMode!,
    _ => 'mcq',
  };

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
          _loadError = tr('This resource is no longer available.');
        } else {
          final source = kIsWeb
              ? await ResourceService().pdfData(resource)
              : (await ResourceService().downloadToFile(resource)).path;
          _course = _courses
              .where((item) => item.courseId == resource.courseId)
              .firstOrNull;
          _filePath = source;
          _resourceId = resource.resourceId;
          _fileName = resource.fileName;
        }
      } catch (_) {
        _loadError = tr('Could not download this PDF. Check your file access.');
      }
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _colors.background,
    body: BrandedArea(
      bottom: false,
      child: Column(
        children: [
          Expanded(
            child: _loading
                ? Center(
                    child: CircularProgressIndicator(color: _colors.primary),
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(24, 12, 24, 18),
                    children: [
                      Row(
                        children: [
                          IconButton(
                            tooltip: tr('Back'),
                            onPressed: () => context.canPop()
                                ? context.pop()
                                : context.go(AppRoutes.aiTutor),
                            icon: const Icon(Icons.arrow_back),
                          ),
                          Text(tr('AI TUTOR'), style: _eyebrow),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.initialMode == 'attach'
                            ? tr('Attach a PDF')
                            : widget.initialMode == 'summary'
                            ? tr('Create an AI summary')
                            : widget.initialMode == 'notes'
                            ? tr('Create AI notes')
                            : tr('Create a practice quiz'),
                        style: _title,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        tr('Turn your resources into a smarter study session.'),
                        style: _subtitle,
                      ),
                      const SizedBox(height: 24),
                      if (_loadError != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(
                            _loadError!,
                            style: TextStyle(color: _colors.error),
                          ),
                        ),
                      Text(
                        tr('SELECT MATERIAL'),
                        style: TextStyle(
                          color: _colors.secondaryText,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 9),
                      _courseSelector(),
                      const SizedBox(height: 10),
                      _resourceSelector(),
                      if (widget.initialMode == 'attach')
                        OutlinedButton.icon(
                          onPressed: _pickPdf,
                          icon: const Icon(Icons.attach_file),
                          label: Text(tr('Choose PDF')),
                        ),
                      if (_filePath != null)
                        TextButton(
                          onPressed: () => setState(() {
                            _filePath = null;
                            _resourceId = null;
                            _fileName = null;
                          }),
                          child: Text(tr('Remove attachment')),
                        ),
                      const SizedBox(height: 20),
                      _questionCountCard(),
                      const SizedBox(height: 14),
                      _difficultyCard(),
                      const SizedBox(height: 26),
                      _generateButton(
                        _mainMode,
                        widget.initialMode == 'summary'
                            ? tr('Generate summary')
                            : widget.initialMode == 'notes'
                            ? tr('Generate notes')
                            : tr('Generate MCQs'),
                      ),
                      const SizedBox(height: 7),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (final (mode, label) in [
                            ('summary', tr('Generate summary')),
                            ('notes', tr('Generate notes')),
                            ('mcq', tr('Generate MCQs')),
                          ])
                            if (mode != _mainMode)
                              TextButton(
                                onPressed: _generating
                                    ? null
                                    : () => _generate(mode),
                                child: Text(label),
                              ),
                        ],
                      ),
                      Center(
                        child: Text(
                          _fileName == null
                              ? tr(
                                  'Use Resource > Enter a topic, then tap Use topic for notes or MCQs. Summaries require a PDF.',
                                )
                              : _topic != null
                              ? tr('Topic selected · Notes and MCQs')
                              : tr('PDF selected'),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: _colors.secondaryText,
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
            color: _colors.tint,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(
            Icons.menu_book_outlined,
            color: _colors.primary,
            size: 20,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr('Course'),
                style: TextStyle(color: _colors.secondaryText, fontSize: 10),
              ),
              DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  isExpanded: true,
                  value: _course?.courseId,
                  hint: Text(tr('Select a course')),
                  items: _courses
                      .map(
                        (course) => DropdownMenuItem(
                          value: course.courseId,
                          child: NameText(
                            '${course.courseName} · ${course.courseCode}',
                            style: TextStyle(
                              color: _colors.text,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: _generating
                      ? null
                      : (id) {
                          setState(() {
                            _course = _courses
                                .where((course) => course.courseId == id)
                                .firstOrNull;
                            if (widget.session == null) {
                              _resourceId = null;
                              _topic = null;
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
            color: _colors.pick(0xFFF5F0FF, 0xFF2A2350),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(
            Icons.description_outlined,
            color: _colors.secondary,
            size: 20,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr('Resource'),
                style: TextStyle(color: _colors.secondaryText, fontSize: 10),
              ),
              DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  isExpanded: true,
                  value: _filePath == null ? _pickResource : 'selected',
                  items: [
                    DropdownMenuItem(
                      value: '__topic__',
                      child: Text(tr('Enter a topic or study text')),
                    ),
                    DropdownMenuItem(
                      value: _pickResource,
                      child: Text(
                        _topic == null
                            ? tr('Choose a PDF from device')
                            : tr('Topic: {topic}', {'topic': _fileName!}),
                        style: TextStyle(
                          color: _colors.text,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (_filePath != null)
                      DropdownMenuItem(
                        value: 'selected',
                        child: NameText(
                          _fileName ?? tr('Selected PDF'),
                          style: TextStyle(
                            color: _colors.text,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                  onChanged: _generating
                      ? null
                      : (value) {
                          if (value == '__topic__') _enterTopic();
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
            Expanded(
              child: Text(
                tr('Number of questions'),
                style: TextStyle(
                  color: _colors.text,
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
                  color: _colors.tint,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Text(
                  '${value.round()}',
                  style: TextStyle(
                    color: _colors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
        ValueListenableBuilder<double>(
          valueListenable: _count,
          builder: (context, value, _) => Slider(
            value: value,
            min: 5,
            max: 20,
            divisions: 15,
            label: '${value.round()}',
            semanticFormatterCallback: (value) =>
                tr('{n} questions', {'n': value.round()}),
            activeColor: _colors.primary,
            onChanged: (value) => _count.value = value,
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('5', style: _scaleText),
            Text('10', style: _scaleText),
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
        Text(
          tr('Difficulty'),
          style: TextStyle(
            color: _colors.text,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          tr('Choose your challenge'),
          style: TextStyle(color: _colors.secondaryText, fontSize: 11),
        ),
        const SizedBox(height: 11),
        Row(
          children: ['Easy', 'Medium', 'Hard'].map((value) {
            final selected = _difficulty == value;
            return Expanded(
              child: Padding(
                padding: const EdgeInsetsDirectional.only(end: 7),
                child: OutlinedButton(
                  onPressed: () => setState(() => _difficulty = value),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 34),
                    padding: EdgeInsets.zero,
                    foregroundColor: selected
                        ? _colors.primary
                        : _colors.secondaryText,
                    backgroundColor: selected ? _colors.tint : _colors.surface,
                    side: BorderSide(
                      color: selected ? _colors.primary : _colors.border,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(tr(value), style: const TextStyle(fontSize: 11)),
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
          _generating
              ? (_topic == null ? tr('Processing PDF…') : tr('Generating…'))
              : label,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    ),
  );

  Future<void> _enterTopic() async {
    String text = '';
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('Topic or study text')),
        content: TextField(
          maxLines: 5,
          maxLength: 8000,
          onChanged: (v) => text = v.trim(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(tr('Cancel')),
          ),
          TextButton(
            onPressed: () {
              if (text.isNotEmpty) Navigator.pop(ctx, text);
            },
            child: Text(tr('Use topic')),
          ),
        ],
      ),
    );
    if (result != null && mounted) {
      setState(() {
        _topic = result;
        _resourceId = null;
        _filePath = null;
        _fileName = String.fromCharCodes(result.runes.take(70));
      });
    }
  }

  Future<void> _pickPdf() async {
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['pdf'],
      );
      if (!mounted || result.isEmpty) return;
      final file = result.first;
      final size = await file.length();
      if (!mounted) return;
      if (file.extension?.toLowerCase() != 'pdf' ||
          size == null ||
          size == 0 ||
          size > 10 * 1024 * 1024 ||
          (!kIsWeb && file.path == null)) {
        _notice(
          size != null && size > 10 * 1024 * 1024
              ? 'PDF must be smaller than 10 MB.'
              : 'Select a readable PDF stored on this device.',
        );
        return;
      }
      final path = kIsWeb
          ? Uri.dataFromBytes(
              await file.readAsBytes(),
              mimeType: 'application/pdf',
            ).toString()
          : file.path;
      if (!mounted) return;
      setState(() {
        _filePath = path;
        _resourceId = null;
        _topic = null;
        _fileName = file.name;
      });
    } catch (_) {
      if (mounted) {
        _notice('Cannot open this PDF. Choose a readable file on your device.');
      }
    }
  }

  Future<void> _generate(String mode) async {
    final course = _course;
    if (course == null) {
      _notice('Select a course first.');
      return;
    }
    if (_generating) return;
    if ((_filePath == null && (_topic == null || mode == 'summary')) ||
        _fileName == null) {
      _notice(
        mode == 'summary'
            ? 'Select a PDF for a summary.'
            : 'Select a PDF or use Resource > Enter a topic.',
      );
      return;
    }
    setState(() => _generating = true);
    try {
      final result = await _materialController.generate(
        filePath: _filePath ?? '',
        topic: _topic,
        fileName: _fileName!,
        courseId: course.courseId,
        courseName: course.courseName,
        mode: mode,
        resourceId: _resourceId,
        questionCount: _count.value.round(),
        difficulty: _difficulty,
      );
      if (!mounted) return;
      if (result == null) {
        _notice('Could not generate study material. Try again.');
        return;
      }

      if (mode == 'mcq') {
        if (result.quizId == null) {
          throw FormatException(tr('No quiz was returned.'));
        }
        _notice('Practice quiz ready.', success: true);
        context.go(
          '${AppRoutes.quiz}?id=${Uri.encodeComponent(result.quizId!)}',
        );
      } else {
        _notice('Study material generated.', success: true);
        final session = MaterialSession(
          result: result,
          filePath: _filePath ?? '',
        );
        context.push(
          mode == 'summary' ? AppRoutes.aiSummary : AppRoutes.aiNotes,
          extra: session,
        );
      }
    } catch (error) {
      if (mounted) {
        _notice(
          error is StateError
              ? error.message
              : 'Could not process your material. Check the file and retry.',
        );
      }
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  void _notice(String message, {bool success = false}) =>
      showNotice(context, message, success: success);
  BoxDecoration _fieldDecoration() => BoxDecoration(
    color: _colors.surface,
    borderRadius: BorderRadius.circular(13),
    border: Border.all(color: _colors.border),
  );
  BoxDecoration _cardDecoration() => BoxDecoration(
    color: _colors.surface,
    borderRadius: BorderRadius.circular(16),
    border: Border.all(color: _colors.border),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withValues(alpha: .035),
        blurRadius: 12,
        offset: const Offset(0, 4),
      ),
    ],
  );

  TextStyle get _eyebrow => TextStyle(
    color: _colors.primary,
    fontSize: 10,
    fontWeight: FontWeight.w800,
  );
  TextStyle get _title =>
      TextStyle(color: _colors.text, fontSize: 25, fontWeight: FontWeight.w700);
  TextStyle get _subtitle =>
      TextStyle(color: _colors.secondaryText, fontSize: 13);
  TextStyle get _scaleText =>
      TextStyle(color: _colors.secondaryText, fontSize: 10);
}
