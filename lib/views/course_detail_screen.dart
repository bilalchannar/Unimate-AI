import '../services/planner_service.dart';
import '../services/resource_service.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../controllers/courses_controller.dart';
import '../models/course_model.dart';
import '../routes/app_routes.dart';
import '../theme/app_colors.dart';
import '../widgets/main_bottom_navigation.dart';

class CourseDetailScreen extends StatefulWidget {
  const CourseDetailScreen({required this.courseId, super.key});
  final String courseId;

  @override
  State<CourseDetailScreen> createState() => _CourseDetailScreenState();
}

class _CourseDetailScreenState extends State<CourseDetailScreen> {
  final _controller = CoursesController();
  CourseModel? _course;
  bool _loading = true;
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      _course = await _controller.getCourse(widget.courseId);
    } catch (_) {
      _course = null;
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _showOptions() async {
    final course = _course;
    if (course == null) return;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(
                Icons.edit_outlined,
                color: AppColors.primary,
              ),
              title: const Text('Edit course'),
              onTap: () {
                Navigator.pop(sheetContext);
                _editCourse(course);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: AppColors.error),
              title: const Text('Delete course'),
              onTap: () {
                Navigator.pop(sheetContext);
                _confirmDelete(course);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editCourse(CourseModel course) async {
    final name = TextEditingController(text: course.courseName);
    final code = TextEditingController(text: course.courseCode);
    final instructor = TextEditingController(text: course.instructor);
    final description = TextEditingController(text: course.description);
    int hours = course.creditHours;
    int progress = course.progress;
    final form = GlobalKey<FormState>();
    final updated = await showDialog<CourseModel>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: Colors.white,
          title: const Text('Edit course'),
          content: Form(
            key: form,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _editField(name, 'Course name'),
                  _editField(code, 'Course code'),
                  DropdownButtonFormField<int>(
                    initialValue: hours.clamp(1, 6),
                    decoration: const InputDecoration(
                      labelText: 'Credit hours',
                    ),
                    items: List.generate(
                      6,
                      (i) => DropdownMenuItem(
                        value: i + 1,
                        child: Text('${i + 1}'),
                      ),
                    ),
                    onChanged: (value) =>
                        setDialogState(() => hours = value ?? hours),
                  ),
                  Text('Course progress: $progress%'),
                  Slider(
                    value: progress.toDouble(),
                    max: 100,
                    divisions: 100,
                    onChanged: (v) =>
                        setDialogState(() => progress = v.round()),
                  ),
                  _editField(instructor, 'Instructor'),
                  _editField(description, 'Description', required: false),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (!form.currentState!.validate()) return;
                Navigator.pop(
                  dialogContext,
                  CourseModel(
                    courseId: course.courseId,
                    courseName: name.text,
                    courseCode: code.text,
                    creditHours: hours,
                    instructor: instructor.text,
                    description: description.text,
                    syllabusUrl: course.syllabusUrl,
                    syllabusFileName: course.syllabusFileName,
                    progress: progress,
                  ),
                );
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    name.dispose();
    code.dispose();
    instructor.dispose();
    description.dispose();
    if (updated == null) return;
    final error = await _controller.save(updated, existingId: course.courseId);
    if (!mounted) return;
    if (error != null) {
      _notice(error);
      return;
    }
    _notice('Course updated.');
    await _load();
  }

  Future<void> _confirmDelete(CourseModel course) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text('Delete course?'),
        content: Text(
          'Remove ${course.courseName} from your courses? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final error = await _controller.delete(course.courseId);
    if (!mounted) return;
    if (error != null) {
      _notice(error);
      return;
    }
    context.pop();
  }

  void _notice(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  @override
  Widget build(BuildContext context) {
    final course = _course;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              children: [
                Expanded(
                  child: _loading
                      ? const Center(
                          child: CircularProgressIndicator(
                            color: AppColors.primary,
                          ),
                        )
                      : course == null
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text('Course could not be found.'),
                              TextButton(
                                onPressed: () => context.go(AppRoutes.courses),
                                child: const Text('Back to courses'),
                              ),
                            ],
                          ),
                        )
                      : ListView(
                          padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
                          children: [
                            Row(
                              children: [
                                IconButton(
                                  onPressed: () => context.pop(),
                                  icon: const Icon(Icons.arrow_back),
                                ),
                                const SizedBox(width: 2),
                                const Expanded(
                                  child: Text(
                                    'COURSE DETAIL',
                                    style: TextStyle(
                                      color: AppColors.primary,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  onPressed: _showOptions,
                                  icon: const Icon(Icons.more_horiz),
                                  style: IconButton.styleFrom(
                                    backgroundColor: Colors.white,
                                    side: const BorderSide(
                                      color: Color(0xFFDCE4F0),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 5),
                            Text(
                              course.courseName,
                              style: const TextStyle(
                                color: AppColors.primaryText,
                                fontSize: 27,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${course.courseCode}  ·  ${course.creditHours} credit hours',
                              style: const TextStyle(
                                color: AppColors.secondaryText,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 15),
                            Container(
                              padding: const EdgeInsets.fromLTRB(
                                15,
                                13,
                                15,
                                12,
                              ),
                              decoration: _cardDecoration(),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Expanded(
                                        child: Text(
                                          'Course progress',
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        '${course.progress}%',
                                        style: const TextStyle(
                                          color: AppColors.primary,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: LinearProgressIndicator(
                                      value: course.progress / 100,
                                      minHeight: 6,
                                      backgroundColor: const Color(0xFFEAF0F6),
                                      color: AppColors.primary,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  const Text(
                                    'Keep up the great work',
                                    style: TextStyle(
                                      color: AppColors.secondaryText,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 15),
                            _tabs(),
                            const SizedBox(height: 20),
                            if (_tab == 0) _materials(course) else _futureTab(),
                            if (_tab == 0) ...[
                              const SizedBox(height: 22),
                              const Text(
                                'About this course',
                                style: TextStyle(
                                  color: AppColors.primaryText,
                                  fontSize: 19,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.all(15),
                                decoration: _cardDecoration(),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      course.description.isEmpty
                                          ? 'No course description provided.'
                                          : course.description,
                                      style: const TextStyle(
                                        color: AppColors.secondaryText,
                                        fontSize: 12,
                                        height: 1.45,
                                      ),
                                    ),
                                    const Padding(
                                      padding: EdgeInsets.symmetric(
                                        vertical: 12,
                                      ),
                                      child: Divider(
                                        height: 1,
                                        color: Color(0xFFDCE4F0),
                                      ),
                                    ),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: _aboutValue(
                                            'INSTRUCTOR',
                                            course.instructor.isEmpty
                                                ? 'Not provided'
                                                : course.instructor,
                                          ),
                                        ),
                                        Expanded(
                                          child: _aboutValue(
                                            'CREDITS',
                                            '${course.creditHours} credit hours',
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 18),
                              OutlinedButton(
                                onPressed: () => context.push(
                                  '${AppRoutes.aiMaterialGenerator}?courseId=${Uri.encodeComponent(course.courseId)}',
                                ),
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size.fromHeight(48),
                                  foregroundColor: AppColors.primary,
                                  side: const BorderSide(
                                    color: Color(0xFFDCE4F0),
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: const Text(
                                  'Open AI notes',
                                  style: TextStyle(fontWeight: FontWeight.w600),
                                ),
                              ),
                            ],
                          ],
                        ),
                ),
                const MainBottomNavigation(selectedIndex: 1),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _tabs() {
    const labels = ['Materials', 'Assignments', 'Quizzes', 'Exams'];
    return Column(
      children: [
        Row(
          children: List.generate(
            labels.length,
            (index) => Expanded(
              child: InkWell(
                onTap: () => setState(() => _tab = index),
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 9),
                  child: Text(
                    labels[index],
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _tab == index
                          ? AppColors.primary
                          : AppColors.secondaryText,
                      fontSize: 12,
                      fontWeight: _tab == index
                          ? FontWeight.w600
                          : FontWeight.w400,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        Stack(
          children: [
            const Divider(height: 1, color: Color(0xFFDCE4F0)),
            Align(
              alignment: Alignment(-1 + _tab * (2 / 3), 0),
              child: Container(
                width: MediaQuery.sizeOf(context).width / 7,
                height: 3,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _materials(CourseModel course) => FutureBuilder(
    future: ResourceService().getResources(),
    builder: (context, snapshot) => Column(
      children: [
        if (snapshot.hasError) const Text('Could not load course materials.'),
        if (snapshot.hasData)
          for (final file in snapshot.data!.where(
            (f) => f.courseId == course.courseId,
          ))
            ListTile(
              title: Text(file.title),
              leading: const Icon(Icons.picture_as_pdf_outlined),
              onTap: () => context.push(AppRoutes.resources, extra: file),
            ),
        TextButton(
          onPressed: () => context.push(AppRoutes.resources),
          child: const Text('Resources library'),
        ),
      ],
    ),
  );
  Widget _futureTab() {
    final type = ['', 'Assignment', 'Quiz', 'Exam'][_tab];
    return FutureBuilder(
      future: PlannerService().getTasks(),
      builder: (context, snapshot) {
        final items = snapshot.data?.where(
          (t) => t.courseId == widget.courseId && t.taskType == type,
        );
        return Column(
          children: [
            if (snapshot.hasError)
              const Text('Could not load tasks.')
            else if (items == null)
              const CircularProgressIndicator()
            else if (items.isEmpty)
              const Text('No items yet.')
            else
              for (final t in items)
                ListTile(
                  title: Text(t.title),
                  subtitle: Text(
                    '${t.dueDate.toLocal().toString().split(" ").first} · ${t.dueTime}',
                  ),
                ),
            TextButton(
              onPressed: () => context.go(AppRoutes.planner),
              child: const Text('Open planner'),
            ),
          ],
        );
      },
    );
  }

  Widget _aboutValue(String label, String value) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: const TextStyle(
          color: AppColors.secondaryText,
          fontSize: 9,
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(height: 4),
      Text(
        value,
        style: const TextStyle(
          color: AppColors.primaryText,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    ],
  );
  Widget _editField(
    TextEditingController controller,
    String label, {
    bool required = true,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: TextFormField(
      controller: controller,
      validator: required
          ? (value) => value == null || value.trim().isEmpty ? 'Required' : null
          : null,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
    ),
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
