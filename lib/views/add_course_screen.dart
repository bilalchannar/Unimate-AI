import '../controllers/resources_controller.dart';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../controllers/courses_controller.dart';
import '../models/course_model.dart';
import '../theme/app_colors.dart';

class AddCourseScreen extends StatefulWidget {
  const AddCourseScreen({super.key});

  @override
  State<AddCourseScreen> createState() => _AddCourseScreenState();
}

class _AddCourseScreenState extends State<AddCourseScreen> {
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
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf'],
    );
    if (!mounted || result.isEmpty) return;
    final file = result.single;
    final fileSize = await file.length();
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
          ? 'Course saved.'
          : 'Course saved. Syllabus upload failed. Retry in Resources library.',
    );
    context.pop(true);
  }

  void _notice(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.background,
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
                    children: [
                      Row(
                        children: [
                          IconButton(
                            onPressed: () => context.pop(),
                            icon: const Icon(Icons.arrow_back),
                          ),
                          const SizedBox(width: 2),
                          const Text(
                            'COURSES',
                            style: TextStyle(
                              color: AppColors.primary,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Add course',
                        style: TextStyle(
                          color: AppColors.primaryText,
                          fontSize: 27,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Add the details for your new course.',
                        style: TextStyle(
                          color: AppColors.secondaryText,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 22),
                      _label('Course name'),
                      _input(_name, hint: 'e.g. Biology 101'),
                      const SizedBox(height: 14),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _label('Course code'),
                                _input(_code, hint: 'e.g. BIO 101'),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _label('Credit hours'),
                                DropdownButtonFormField<int>(
                                  initialValue: _creditHours,
                                  decoration: _inputDecoration(),
                                  hint: const Text(
                                    'Select',
                                    style: TextStyle(
                                      color: Color(0xFF94A3B8),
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
                      _label('Instructor'),
                      _input(_instructor, hint: 'e.g. Dr. Wilson'),
                      const SizedBox(height: 14),
                      _label('Description'),
                      _input(
                        _description,
                        hint: 'Add a short course description',
                        maxLines: 3,
                        required: false,
                      ),
                      const SizedBox(height: 14),
                      _label('Syllabus'),
                      InkWell(
                        onTap: _pickSyllabus,
                        borderRadius: BorderRadius.circular(13),
                        child: Container(
                          padding: const EdgeInsets.all(13),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(13),
                            border: Border.all(color: const Color(0xFFDCE4F0)),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEEF0FF),
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                child: const Icon(
                                  Icons.upload_outlined,
                                  color: AppColors.primary,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _syllabus?.name ?? 'Upload syllabus',
                                      style: const TextStyle(
                                        color: AppColors.primary,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      _syllabus == null
                                          ? 'PDF up to 10 MB'
                                          : '${((_syllabus!.lengthSync() ?? 0) / (1024 * 1024)).toStringAsFixed(2)} MB',
                                      style: const TextStyle(
                                        color: AppColors.secondaryText,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (_syllabus != null)
                                IconButton(
                                  onPressed: () =>
                                      setState(() => _syllabus = null),
                                  icon: const Icon(
                                    Icons.close,
                                    size: 18,
                                    color: AppColors.secondaryText,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      if (_syllabus != null) ...[
                        const SizedBox(height: 5),
                        const Text(
                          'The syllabus will be uploaded to Resources library.',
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
                            : const Text(
                                'Save course',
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
      style: const TextStyle(
        color: AppColors.primaryText,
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
    style: const TextStyle(fontSize: 13, color: AppColors.primaryText),
    validator: required
        ? (value) => value == null || value.trim().isEmpty
              ? 'This field is required.'
              : null
        : null,
    decoration: _inputDecoration(hint: hint),
  );

  InputDecoration _inputDecoration({String? hint}) => InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0xFFDCE4F0)),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0xFFDCE4F0)),
    ),
  );
}
