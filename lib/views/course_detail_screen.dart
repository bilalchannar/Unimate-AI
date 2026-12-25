import '../widgets/app_notice.dart';
import '../widgets/unimate_logo.dart';
import '../services/planner_service.dart';
import '../services/resource_service.dart';
import '../services/student_store.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../controllers/courses_controller.dart';
import '../models/course_model.dart';
import '../models/planner_task_model.dart';
import '../models/resource_model.dart';
import '../routes/app_routes.dart';
import '../l10n/tr.dart';
import '../theme/app_palette.dart';
import '../widgets/controller_scope.dart';
import '../widgets/main_bottom_navigation.dart';
import '../widgets/app_dialog.dart';
import '../widgets/app_dropdown.dart';
import '../widgets/app_sheet.dart';
import '../widgets/app_tile.dart';
import '../widgets/empty_state_widget.dart';

class CourseDetailScreen extends StatefulWidget {
  const CourseDetailScreen({required this.courseId, super.key});
  final String courseId;

  @override
  State<CourseDetailScreen> createState() => _CourseDetailScreenState();
}

class _CourseDetailScreenState extends State<CourseDetailScreen> {
  AppPalette get _colors => AppPalette.of(context);
  final _controller = CoursesController();
  CourseModel? _course;
  bool _loading = true;
  int _tab = 0;
  // Kept here, because a request inside build() is sent again on every rebuild.
  Future<List<ResourceModel>>? _files;
  Future<List<PlannerTaskModel>>? _tasks;

  @override
  void initState() {
    super.initState();
    StudentStore.changed.addListener(_reloadTabs);
    _load();
  }

  @override
  void dispose() {
    StudentStore.changed.removeListener(_reloadTabs);
    super.dispose();
  }

  void _reloadTabs() => setState(() => _files = _tasks = null);

  @override
  void didUpdateWidget(CourseDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.courseId != widget.courseId) _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _files = _tasks = null;
    });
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
    await showAppSheet<void>(
      context,
      title: course.courseName,
      subtitle: course.courseCode,
      children: (sheetContext) => [
        AppTile(
          icon: Icons.edit_outlined,
          title: tr('Edit course'),
          onTap: () {
            Navigator.pop(sheetContext);
            _editCourse(course);
          },
        ),
        AppTile(
          icon: Icons.delete_outline,
          color: _colors.error,
          title: tr('Delete course'),
          onTap: () {
            Navigator.pop(sheetContext);
            _confirmDelete(course);
          },
        ),
      ],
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
      builder: (dialogContext) => ControllerScope(
        controllers: [name, code, instructor, description],
        child: StatefulBuilder(
          builder: (context, setDialogState) => AppDialog(
            icon: Icons.edit_note_rounded,
            title: tr('Edit course'),
            subtitle: course.courseName,
            action: tr('Save'),
            onAction: () {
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
            child: Form(
              autovalidateMode: AutovalidateMode.onUserInteraction,
              key: form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _editField(name, tr('Course name'), Icons.menu_book_outlined),
                  _editField(code, tr('Course code'), Icons.tag_rounded),
                  AppDropdown<int>(
                    value: hours.clamp(1, 6),
                    options: const [1, 2, 3, 4, 5, 6],
                    textOf: (hours) => '$hours',
                    decoration: InputDecoration(
                      labelText: tr('Credit hours'),
                      prefixIcon: const Icon(Icons.schedule_outlined, size: 19),
                    ),
                    onChanged: (value) =>
                        setDialogState(() => hours = value ?? hours),
                  ),
                  const SizedBox(height: 14),
                  _editField(
                    instructor,
                    tr('Instructor'),
                    Icons.person_outline,
                  ),
                  _editField(
                    description,
                    tr('Description'),
                    Icons.notes_outlined,
                    required: false,
                  ),
                  Container(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 2),
                    decoration: BoxDecoration(
                      color: _colors.background,
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(color: _colors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr('Course progress: {n}%', {'n': progress}),
                          style: TextStyle(
                            color: _colors.text,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Slider(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          value: progress.toDouble(),
                          max: 100,
                          divisions: 100,
                          onChanged: (v) =>
                              setDialogState(() => progress = v.round()),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (updated == null) return;
    final error = await _controller.save(updated, existingId: course.courseId);
    if (!mounted) return;
    if (error != null) {
      _notice(error);
      return;
    }
    _notice('Course updated.', success: true);
    await _load();
  }

  Future<void> _confirmDelete(CourseModel course) async {
    final confirmed = await confirmAction(
      context,
      icon: Icons.delete_outline,
      title: tr('Delete course?'),
      message: tr('Remove {title} from your courses? This cannot be undone.', {
        'title': course.courseName,
      }),
      action: tr('Delete'),
      isDanger: true,
    );
    if (!confirmed) return;
    final error = await _controller.delete(course.courseId);
    if (!mounted) return;
    if (error != null) {
      _notice(error);
      return;
    }
    _notice('Course deleted.', success: true);
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.courses);
    }
  }

  void _notice(String message, {bool success = false}) =>
      showNotice(context, message, success: success);

  @override
  Widget build(BuildContext context) {
    final course = _course;
    return Scaffold(
      backgroundColor: _colors.background,
      body: BrandedArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              children: [
                Expanded(
                  child: _loading
                      ? Center(
                          child: CircularProgressIndicator(
                            color: _colors.primary,
                          ),
                        )
                      : course == null
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(tr('Course could not be found.')),
                              TextButton(
                                onPressed: () => context.go(AppRoutes.courses),
                                child: Text(tr('Back to courses')),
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
                                  tooltip: tr('Back'),
                                  onPressed: () => context.canPop()
                                      ? context.pop()
                                      : context.go(AppRoutes.courses),
                                  icon: const Icon(Icons.arrow_back),
                                ),
                                const SizedBox(width: 2),
                                Expanded(
                                  child: Text(
                                    tr('COURSE DETAIL'),
                                    style: TextStyle(
                                      color: _colors.primary,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: tr('Course options'),
                                  onPressed: _showOptions,
                                  icon: const Icon(Icons.more_horiz),
                                  style: IconButton.styleFrom(
                                    backgroundColor: _colors.surface,
                                    side: BorderSide(color: _colors.border),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 5),
                            Text(
                              course.courseName,
                              style: TextStyle(
                                color: _colors.text,
                                fontSize: 27,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              trJoin([
                                course.courseCode,
                                tr('{n} credit hours', {
                                  'n': course.creditHours,
                                }),
                              ]),
                              style: TextStyle(
                                color: _colors.secondaryText,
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
                                      Expanded(
                                        child: Text(
                                          tr('Course progress'),
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        '${course.progress}%',
                                        style: TextStyle(
                                          color: _colors.primary,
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
                                      backgroundColor: _colors.track,
                                      color: _colors.primary,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    tr('Keep up the great work'),
                                    style: TextStyle(
                                      color: _colors.secondaryText,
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
                              Text(
                                tr('About this course'),
                                style: TextStyle(
                                  color: _colors.text,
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
                                          ? tr(
                                              'No course description provided.',
                                            )
                                          : course.description,
                                      style: TextStyle(
                                        color: _colors.secondaryText,
                                        fontSize: 12,
                                        height: 1.45,
                                      ),
                                    ),
                                    Padding(
                                      padding: EdgeInsets.symmetric(
                                        vertical: 12,
                                      ),
                                      child: Divider(
                                        height: 1,
                                        color: _colors.border,
                                      ),
                                    ),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: _aboutValue(
                                            tr('INSTRUCTOR'),
                                            course.instructor.isEmpty
                                                ? tr('Not provided')
                                                : course.instructor,
                                          ),
                                        ),
                                        Expanded(
                                          child: _aboutValue(
                                            tr('CREDITS'),
                                            tr('{n} credit hours', {
                                              'n': course.creditHours,
                                            }),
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
                                  '${AppRoutes.aiMaterialGenerator}?courseId=${Uri.encodeComponent(course.courseId)}&mode=notes',
                                ),
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size.fromHeight(48),
                                  foregroundColor: _colors.primary,
                                  side: BorderSide(color: _colors.border),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: Text(
                                  tr('Open AI notes'),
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
                    tr(labels[index]),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _tab == index
                          ? _colors.primary
                          : _colors.secondaryText,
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
            Divider(height: 1, color: _colors.border),
            Align(
              alignment: AlignmentDirectional(-1 + _tab * (2 / 3), 0),
              child: Container(
                width: MediaQuery.sizeOf(context).width / 7,
                height: 3,
                decoration: BoxDecoration(
                  color: _colors.primary,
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
    future: _files ??= ResourceService().getResources(),
    builder: (context, snapshot) {
      final files = snapshot.data?.where((f) => f.courseId == course.courseId);
      return _tabList(
        failed: snapshot.hasError
            ? tr('Could not load course materials.')
            : null,
        emptyIcon: Icons.folder_open_outlined,
        items: files == null
            ? null
            : [
                for (final file in files)
                  AppTile(
                    icon: Icons.picture_as_pdf_outlined,
                    title: file.title,
                    isName: true,
                    onTap: () => context.push(AppRoutes.resources, extra: file),
                  ),
              ],
        link: tr('Resources library'),
        onLink: () => context.push(AppRoutes.resources),
      );
    },
  );

  Widget _futureTab() {
    final type = ['', 'Assignment', 'Quiz', 'Exam'][_tab];
    return FutureBuilder(
      future: _tasks ??= PlannerService().getTasks(),
      builder: (context, snapshot) {
        final tasks = snapshot.data?.where(
          (t) => t.courseId == widget.courseId && t.taskType == type,
        );
        return _tabList(
          failed: snapshot.hasError ? tr('Could not load tasks.') : null,
          emptyIcon: Icons.event_available_outlined,
          items: tasks == null
              ? null
              : [
                  for (final task in tasks)
                    AppTile(
                      icon: task.isCompleted
                          ? Icons.check_circle_outline
                          : Icons.event_note_outlined,
                      color: task.isCompleted ? _colors.success : null,
                      title: task.title,
                      isName: true,
                      subtitle: trJoin([
                        trDate('MMM d, y', task.dueDate),
                        trTime(task.dueDate),
                      ]),
                    ),
                ],
          link: tr('Open planner'),
          onLink: () => context.go(AppRoutes.planner),
        );
      },
    );
  }

  /// The items of a tab once they are loaded, and a [link] to all of them.
  Widget _tabList({
    required String? failed,
    required IconData emptyIcon,
    required List<Widget>? items,
    required String link,
    required VoidCallback onLink,
  }) => Column(
    children: [
      if (failed != null)
        EmptyStateWidget.failed(message: failed)
      else if (items == null)
        const Padding(
          padding: EdgeInsets.all(24),
          child: CircularProgressIndicator(),
        )
      else if (items.isEmpty)
        EmptyStateWidget(icon: emptyIcon, message: tr('No items yet.'))
      else
        ...items,
      const SizedBox(height: 8),
      SizedBox(
        width: double.infinity,
        child: OutlinedButton(onPressed: onLink, child: Text(link)),
      ),
    ],
  );

  Widget _aboutValue(String label, String value) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: TextStyle(
          color: _colors.secondaryText,
          fontSize: 9,
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(height: 4),
      Text(
        value,
        style: TextStyle(
          color: _colors.text,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    ],
  );
  Widget _editField(
    TextEditingController controller,
    String label,
    IconData icon, {
    bool required = true,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: TextFormField(
      controller: controller,
      validator: required
          ? (value) =>
                value == null || value.trim().isEmpty ? tr('Required') : null
          : null,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 19),
      ),
    ),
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
}
