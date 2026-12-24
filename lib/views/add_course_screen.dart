import '../l10n/tr.dart';
import '../widgets/app_notice.dart';
import '../widgets/unimate_logo.dart';
import '../widgets/name_text.dart';
import '../controllers/resources_controller.dart';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../controllers/courses_controller.dart';
import '../models/course_model.dart';
import '../theme/app_colors.dart';
import '../theme/app_palette.dart';

class AddCourseScreen extends StatefulWidget {
  const AddCourseScreen({super.key});

  @override
  State<AddCourseScreen> createState() => _AddCourseScreenState();
}

class _AddCourseScreenState extends State<AddCourseScreen> {
  AppPalette get _colors => AppPalette.of(context);
  final _formKey = GlobalKey<FormState>();
  final _controller = CoursesController();
  final _name = TextEditingController();
  final _code = TextEditingController();
  final _instructor = TextEditingController();
  final _description = TextEditingController();
  int? _creditHours;
  PlatformFile? _syllabus;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _code.dispose();
    _instructor.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _pickSyllabus() async {
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['pdf'],
      );
      if (!mounted || result.isEmpty) return;
      final file = result.single;
      final fileSize = await file.length();
      if (!mounted) return;
      if (fileSize == null) {
        _notice(
          'Could not check the selected file size. Please try another PDF.',
        );
        return;
      }
      if (fileSize > 10 * 1024 * 1024) {
        _notice('Choose a PDF smaller than 10 MB.');
        return;
      }
      if (file.extension?.toLowerCase() != 'pdf') {
        _notice('Please select a PDF file.');
        return;
      }
      setState(() => _syllabus = file);
    } catch (_) {
      if (mounted) {
        _notice('Cannot open this PDF. Choose a readable file on your device.');
      }
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _creditHours == null) {
      if (_creditHours == null) _notice('Select the course credit hours.');
      return;
    }
    setState(() => _saving = true);
    final course = CourseModel(
      courseId: '',
      courseName: _name.text,
      courseCode: _code.text,
      creditHours: _creditHours!,
      instructor: _instructor.text,
      description: _description.text,
      syllabusFileName: null,
    );
    final error = await _controller.save(course);
    if (!mounted) return;
    if (error != null) setState(() => _saving = false);
    if (error != null) {
      _notice(error);
      return;
    }
    final pdf = _syllabus;
    String? failure;
    if (pdf != null) {
      final saved = CourseModel.fromMap(_controller.savedId!, course.toMap());
      failure = await ResourcesController().upload(
        file: pdf,
        course: saved,
        onProgress: (_) {},
      );
    }
    if (!mounted) return;
    _notice(
      failure == null
          ? (pdf == null
                ? tr('Course saved.')
                : tr('Course saved and syllabus uploaded.'))
          : '${tr('Course saved. Syllabus upload failed.')} ${tr(failure)}',
      success: failure == null,
    );
    if (context.canPop()) {
      context.pop(true);
    } else {
      context.go('/courses');
    }
  }

  void _notice(String message, {bool success = false}) =>
      showNotice(context, message, success: success);

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _colors.background,
    body: BrandedArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Form(
            autovalidateMode: AutovalidateMode.onUserInteraction,
            key: _formKey,
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(24, 12, 24, 90),
                    children: [
                      Row(
                        children: [
                          IconButton(
                            tooltip: tr('Back'),
                            onPressed: () => context.canPop()
                                ? context.pop()
                                : context.go('/courses'),
                            icon: const Icon(Icons.arrow_back),
                          ),
                          const SizedBox(width: 2),
                          Text(
                            tr('COURSES'),
                            style: TextStyle(
                              color: _colors.primary,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        tr('Add course'),
                        style: TextStyle(
                          color: _colors.text,
                          fontSize: 27,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        tr('Add the details for your new course.'),
                        style: TextStyle(
                          color: _colors.secondaryText,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 22),
                      _label(tr('Course name')),
                      _input(_name, hint: tr('e.g. Biology 101')),
                      const SizedBox(height: 14),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _label(tr('Course code')),
                                _input(_code, hint: tr('e.g. BIO 101')),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _label(tr('Credit hours')),
                                DropdownButtonFormField<int>(
                                  initialValue: _creditHours,
                                  decoration: _inputDecoration(),
                                  hint: Text(
                                    tr('Select'),
                                    style: TextStyle(
                                      color: _colors.hint,
                                      fontSize: 13,
                                    ),
                                  ),
                                  items: List.generate(
                                    6,
                                    (i) => DropdownMenuItem(
                                      value: i + 1,
                                      child: Text(
                                        '${i + 1} ${i == 0 ? 'hour' : 'hours'}',
                                      ),
                                    ),
                                  ),
                                  onChanged: (value) =>
                                      setState(() => _creditHours = value),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      _label(tr('Instructor')),
                      _input(_instructor, hint: tr('e.g. Dr. Wilson')),
                      const SizedBox(height: 14),
                      _label(tr('Description')),
                      _input(
                        _description,
                        hint: tr('Add a short course description'),
                        maxLines: 3,
                        required: false,
                      ),
                      const SizedBox(height: 14),
                      _label(tr('Syllabus')),
                      InkWell(
                        onTap: _pickSyllabus,
                        borderRadius: BorderRadius.circular(13),
                        child: Container(
                          padding: const EdgeInsets.all(13),
                          decoration: BoxDecoration(
                            color: _colors.surface,
                            borderRadius: BorderRadius.circular(13),
                            border: Border.all(color: _colors.border),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: _colors.tint,
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                child: Icon(
                                  Icons.upload_outlined,
                                  color: _colors.primary,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    NameText(
                                      _syllabus?.name ?? tr('Upload syllabus'),
                                      style: TextStyle(
                                        color: _colors.primary,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      _syllabus == null
                                          ? tr('PDF up to 10 MB')
                                          : '${((_syllabus!.lengthSync() ?? 0) / (1024 * 1024)).toStringAsFixed(2)} MB',
                                      style: TextStyle(
                                        color: _colors.secondaryText,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (_syllabus != null)
                                IconButton(
                                  tooltip: tr('Remove file'),
                                  onPressed: () =>
                                      setState(() => _syllabus = null),
                                  icon: Icon(
                                    Icons.close,
                                    size: 18,
                                    color: _colors.secondaryText,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      if (_syllabus != null) ...[
                        const SizedBox(height: 5),
                        Text(
                          tr(
                            'The syllabus will be uploaded to Resources library.',
                          ),
                          style: TextStyle(
                            color: AppColors.warning,
                            fontSize: 11,
                          ),
                        ),
                      ],
                      const SizedBox(height: 65),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 18),
                  child: SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: AppColors.signatureGradient,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ElevatedButton(
                        onPressed: _saving ? null : _save,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          disabledBackgroundColor: Colors.transparent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: _saving
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                tr('Save course'),
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 7),
    child: Text(
      text,
      style: TextStyle(
        color: _colors.text,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
    ),
  );

  Widget _input(
    TextEditingController controller, {
    required String hint,
    int maxLines = 1,
    bool required = true,
  }) => TextFormField(
    controller: controller,
    maxLines: maxLines,
    style: TextStyle(fontSize: 13, color: _colors.text),
    validator: required
        ? (value) => value == null || value.trim().isEmpty
              ? tr('This field is required.')
              : null
        : null,
    decoration: _inputDecoration(hint: hint),
  );

  InputDecoration _inputDecoration({String? hint}) => InputDecoration(
    hintText: hint,
    hintStyle: TextStyle(color: _colors.hint, fontSize: 13),
    filled: true,
    fillColor: _colors.surface,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: _colors.border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: _colors.border),
    ),
  );
}
