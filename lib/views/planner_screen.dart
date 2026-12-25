import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';

import '../services/student_store.dart';
import '../widgets/semester_label.dart';
import '../widgets/app_notice.dart';
import '../widgets/unimate_logo.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../controllers/courses_controller.dart';
import '../controllers/planner_controller.dart';
import '../models/course_model.dart';
import '../l10n/tr.dart';
import '../models/planner_task_model.dart';
import '../services/app_preferences.dart';
import '../services/notification_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_palette.dart';
import '../widgets/controller_scope.dart';
import '../widgets/main_bottom_navigation.dart';
import '../widgets/name_text.dart';
import '../widgets/app_dialog.dart';
import '../widgets/app_dropdown.dart';
import '../widgets/app_pickers.dart';
import '../widgets/app_sheet.dart';
import '../widgets/app_tile.dart';
import '../widgets/custom_button.dart';
import '../widgets/empty_state_widget.dart';

class PlannerScreen extends StatefulWidget {
  const PlannerScreen({super.key});

  @override
  State<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends State<PlannerScreen> {
  AppPalette get _colors => AppPalette.of(context);
  final _controller = PlannerController();
  final _coursesController = CoursesController();
  List<CourseModel> _courses = [];
  int _tab = 0;
  int _sort = 0;
  bool _loading = true;

  static const _types = ['Assignment', 'Quiz', 'Exam'];
  static const _typeLabels = ['Assignments', 'Quizzes', 'Exams'];
  static const _priorities = ['High', 'Medium', 'Low'];

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((prefs) {
      if (mounted) setState(() => _sort = prefs.getInt('plannerSort') ?? 0);
    });
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    await Future.wait([_controller.load(), _coursesController.load()]);
    _courses = _coursesController.courses;
    if (mounted) setState(() => _loading = false);
  }

  List<PlannerTaskModel> get _visibleTasks {
    final tasks = _controller.tasks
        .where((task) => task.taskType == _types[_tab] && !task.isCompleted)
        .toList();
    if (_sort == 0) {
      tasks.sort((a, b) => a.dueDate.compareTo(b.dueDate));
    } else {
      const rank = {'High': 0, 'Medium': 1, 'Low': 2};
      tasks.sort((a, b) => rank[a.priority]!.compareTo(rank[b.priority]!));
    }
    return tasks;
  }

  DateTime get _weekStart {
    final now = DateTime.now();
    return DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(Duration(days: now.weekday - 1));
  }

  String get _weekLabel =>
      trDateRange(_weekStart, _weekStart.add(const Duration(days: 6)));

  int get _weekTaskCount => _controller.tasks
      .where(
        (task) =>
            !task.isCompleted &&
            task.taskType != 'Class' &&
            !task.dueDate.isBefore(_weekStart) &&
            task.dueDate.isBefore(_weekStart.add(const Duration(days: 7))),
      )
      .length;

  @override
  Widget build(BuildContext context) {
    final tasks = _visibleTasks;
    return Scaffold(
      backgroundColor: _colors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _brandHeader(),
            Expanded(
              child: RefreshIndicator(
                color: _colors.primary,
                onRefresh: _load,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                  children: [
                    Text(
                      tr('ACADEMIC PLANNER'),
                      style: TextStyle(
                        color: _colors.primary,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: trSpacing(.8),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      tr('Planner'),
                      style: TextStyle(
                        color: _colors.text,
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      tr('Manage assignments, quizzes, and exams.'),
                      style: TextStyle(
                        color: _colors.secondaryText,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 15),
                    _learningTools(),
                    const SizedBox(height: 12),
                    _weekCard(),
                    const SizedBox(height: 14),
                    _categoryTabs(),
                    const SizedBox(height: 15),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            tr('Upcoming'),
                            style: TextStyle(
                              color: _colors.text,
                              fontSize: 19,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: _toggleSort,
                          icon: const Icon(Icons.sort, size: 15),
                          label: Text(
                            _sort == 0
                                ? tr('Most urgent first')
                                : tr('Priority first'),
                          ),
                          style: TextButton.styleFrom(
                            minimumSize: const Size(140, 48),
                            foregroundColor: _colors.secondaryText,
                            textStyle: const TextStyle(fontSize: 11),
                            padding: EdgeInsets.zero,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    if (_loading)
                      Padding(
                        padding: EdgeInsets.all(30),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: _colors.primary,
                          ),
                        ),
                      )
                    else if (_controller.errorMessage != null)
                      EmptyStateWidget.failed(
                        message: tr(_controller.errorMessage!),
                        onRetry: _load,
                      )
                    else if (tasks.isEmpty)
                      EmptyStateWidget(
                        icon: Icons.event_available_outlined,
                        message: tr(
                          'No upcoming {items} yet. Add a task to get started.',
                          {'items': tr(_typeLabels[_tab]).toLowerCase()},
                        ),
                      )
                    else
                      ...tasks.map(
                        (task) => Padding(
                          padding: const EdgeInsets.only(bottom: 9),
                          child: _taskCard(task),
                        ),
                      ),
                    if (_controller.tasks.any(
                      (t) => t.isCompleted && t.taskType == _types[_tab],
                    ))
                      ExpansionTile(
                        title: Text(tr('Completed')),
                        children: [
                          for (final t in _controller.tasks)
                            if (t.isCompleted && t.taskType == _types[_tab])
                              AppTile(
                                icon: Icons.check_circle_outline,
                                color: _colors.success,
                                title: t.title,
                                subtitle: t.courseCode,
                                isName: true,
                                onTap: () => _showTaskDetails(t),
                              ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
            const MainBottomNavigation(selectedIndex: 2),
          ],
        ),
      ),
    );
  }

  Widget _brandHeader() => Container(
    height: 64,
    padding: const EdgeInsets.symmetric(horizontal: 20),
    decoration: BoxDecoration(
      color: _colors.surface,
      border: Border(bottom: BorderSide(color: _colors.divider)),
    ),
    child: Row(
      children: [
        const UniMateLogo(),
        const SizedBox(width: 9),
        const UniMateWordmark(),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: _colors.tint,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            children: [
              Icon(
                Icons.calendar_month_outlined,
                color: _colors.primary,
                size: 13,
              ),
              SizedBox(width: 5),
              SemesterLabel(),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _weekCard() => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: _colors.tint,
      border: Border.all(color: _colors.tintBorder),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: _colors.surface,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            Icons.calendar_month_outlined,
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
                _weekLabel,
                style: TextStyle(
                  color: _colors.text,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                trCount(
                  _weekTaskCount,
                  '{n} task due this week',
                  '{n} tasks due this week',
                ),
                style: TextStyle(color: _colors.secondaryText, fontSize: 11),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 37,
          child: ElevatedButton.icon(
            onPressed: () => _openTaskForm(),
            icon: const Icon(Icons.add, size: 15),
            label: Text(tr('Add task'), style: TextStyle(fontSize: 11)),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _learningTools() {
    Widget button(IconData icon, String label, VoidCallback onPressed) =>
        Expanded(
          child: OutlinedButton.icon(
            onPressed: onPressed,
            icon: Icon(icon, size: 17),
            label: FittedBox(fit: BoxFit.scaleDown, child: Text(label)),
            style: OutlinedButton.styleFrom(
              foregroundColor: _colors.primary,
              side: BorderSide(color: _colors.border),
              backgroundColor: _colors.surface,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              textStyle: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        );
    return Row(
      children: [
        button(Icons.add, tr('Add task / exam'), () => _openTaskForm()),
        const SizedBox(width: 8),
        button(
          Icons.insights_outlined,
          tr('Study insights'),
          _openLearningTools,
        ),
      ],
    );
  }

  void _openLearningTools() {
    showAppSheet<void>(
      context,
      title: tr('Study insights'),
      subtitle: tr('See where you stand and what to study next.'),
      children: (sheetContext) => [
        for (final (icon, label, page) in [
          (
            Icons.track_changes_outlined,
            tr('Weak topics'),
            'learning/weak-topics',
          ),
          (
            Icons.assessment_outlined,
            tr('Exam preparation report'),
            'learning/exam-report',
          ),
          (Icons.quiz_outlined, tr('Available practice quizzes'), 'quiz'),
          (Icons.auto_awesome_outlined, tr('Study Plan'), 'study-plan'),
        ])
          AppTile(
            icon: icon,
            title: label,
            onTap: () {
              Navigator.pop(sheetContext);
              context.push('/$page');
            },
          ),
      ],
    );
  }

  Widget _categoryTabs() => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: _colors.muted,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      children: List.generate(_types.length, (index) {
        final active = _tab == index;
        return Expanded(
          child: InkWell(
            onTap: () => setState(() => _tab = index),
            borderRadius: BorderRadius.circular(11),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: active ? _colors.surface : Colors.transparent,
                borderRadius: BorderRadius.circular(11),
                boxShadow: active
                    ? [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: .04),
                          blurRadius: 5,
                        ),
                      ]
                    : null,
              ),
              child: Text(
                tr(_typeLabels[index]),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: active ? _colors.primary : _colors.secondaryText,
                  fontSize: 12,
                  fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ),
          ),
        );
      }),
    ),
  );

  Color _priorityColor(PlannerTaskModel task) => switch (task.priority) {
    'High' => _colors.pick(0xFFDC2626, 0xFFF87171),
    'Medium' => _colors.pick(0xFFB45309, 0xFFFBBF24),
    _ => _colors.pick(0xFF15803D, 0xFF4ADE80),
  };

  Widget _taskCard(PlannerTaskModel task) {
    final overdue = task.dueDate.isBefore(DateTime.now());
    final priorityColor = _priorityColor(task);
    return InkWell(
      onTap: () => _showTaskDetails(task),
      borderRadius: BorderRadius.circular(15),
      child: Container(
        padding: const EdgeInsets.all(11),
        decoration: _cardDecoration(),
        child: Row(
          children: [
            Container(
              width: 45,
              height: 48,
              decoration: BoxDecoration(
                color: overdue
                    ? _colors.pick(0xFFFFEEEE, 0xFF3B1820)
                    : _colors.muted,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    trDate('EEE', task.dueDate).toUpperCase(),
                    style: TextStyle(
                      color: overdue ? _colors.error : _colors.secondaryText,
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    trDate('d', task.dueDate),
                    style: TextStyle(
                      color: overdue ? _colors.error : _colors.text,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  NameText(
                    task.title,
                    style: TextStyle(
                      color: _colors.text,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    trJoin([
                      task.courseCode,
                      trDate('EEE, h:mm a', task.dueDate),
                      if (overdue) tr('Overdue'),
                    ]),
                    style: TextStyle(
                      color: overdue ? _colors.error : _colors.secondaryText,
                      fontSize: 10,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 5),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: priorityColor.withValues(alpha: .08),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                tr(task.priority),
                style: TextStyle(
                  color: priorityColor,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _toggleSort() async {
    setState(() => _sort = 1 - _sort);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('plannerSort', _sort);
  }

  Future<void> _openTaskForm({
    PlannerTaskModel? existing,
    bool examMode = false,
  }) async {
    if (_courses.isEmpty) {
      _notice('Add a course before creating a planner task.');
      return;
    }
    final form = GlobalKey<FormState>();
    final title = TextEditingController(text: existing?.title ?? '');
    final description = TextEditingController(
      text: existing?.description ?? '',
    );
    var type = examMode ? 'Exam' : existing?.taskType ?? _types[_tab];
    var isExam = type == 'Exam';
    var courseId = existing?.courseId ?? _courses.first.courseId;
    var dueDate =
        existing?.dueDate ??
        DateUtils.dateOnly(DateTime.now())
            .add(const Duration(hours: 47, minutes: 59));
    var priority = existing?.priority ?? 'Medium';
    final result = await showDialog<PlannerTaskModel>(
      context: context,
      builder: (dialogContext) => ControllerScope(
        controllers: [title, description],
        child: StatefulBuilder(
          builder: (context, setDialog) => AppDialog(
            icon: isExam ? Icons.school_outlined : Icons.task_alt_rounded,
            title: existing == null ? tr('Add Task / Exam') : tr('Edit task'),
            subtitle: tr('Set a deadline and keep everything in one place.'),
            action: tr('Save'),
            onAction: () {
              if (!form.currentState!.validate()) return;
              final course = _courses.firstWhere(
                (item) => item.courseId == courseId,
              );
              Navigator.pop(
                dialogContext,
                PlannerTaskModel(
                  taskId: existing?.taskId ?? '',
                  title: title.text,
                  description: description.text,
                  taskType: type,
                  courseId: course.courseId,
                  courseName: course.courseName,
                  courseCode: course.courseCode,
                  dueDate: dueDate,
                  dueTime: DateFormat('h:mm a').format(dueDate),
                  priority: priority,
                  isCompleted: existing?.isCompleted ?? false,
                ),
              );
            },
            child: Form(
              autovalidateMode: AutovalidateMode.onUserInteraction,
              key: form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SegmentedButton<bool>(
                    showSelectedIcon: false,
                    expandedInsets: EdgeInsets.zero,
                    segments: [
                      ButtonSegment(
                        value: false,
                        icon: const Icon(Icons.assignment_outlined, size: 18),
                        label: Text(tr('Task')),
                      ),
                      ButtonSegment(
                        value: true,
                        icon: const Icon(Icons.school_outlined, size: 18),
                        label: Text(tr('Exam')),
                      ),
                    ],
                    selected: {isExam},
                    onSelectionChanged: (value) => setDialog(() {
                      isExam = value.first;
                      type = isExam ? 'Exam' : 'Assignment';
                    }),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: title,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      labelText: tr('Title'),
                      prefixIcon: const Icon(Icons.edit_outlined, size: 19),
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? tr('Enter a title.')
                        : null,
                  ),
                  const SizedBox(height: 14),
                  AppDropdown<String>(
                    value: courseId,
                    options: [for (final course in _courses) course.courseId],
                    textOf: (id) {
                      final course = _courses.firstWhere(
                        (item) => item.courseId == id,
                      );
                      return '${course.courseName} · ${course.courseCode}';
                    },
                    decoration: InputDecoration(
                      labelText: tr('Course'),
                      prefixIcon: const Icon(
                        Icons.menu_book_outlined,
                        size: 19,
                      ),
                    ),
                    onChanged: (value) =>
                        setDialog(() => courseId = value ?? courseId),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      if (!isExam) ...[
                        Expanded(
                          child: AppDropdown<String>(
                            value: type == 'Quiz' ? 'Quiz' : 'Assignment',
                            options: const ['Assignment', 'Quiz'],
                            textOf: tr,
                            decoration: InputDecoration(
                              labelText: tr('Task type'),
                            ),
                            onChanged: (value) =>
                                setDialog(() => type = value ?? type),
                          ),
                        ),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        child: AppDropdown<String>(
                          value: priority,
                          options: _priorities,
                          textOf: tr,
                          decoration: InputDecoration(
                            labelText: tr('Priority'),
                          ),
                          onChanged: (value) =>
                              setDialog(() => priority = value ?? priority),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: PickerField(
                          icon: Icons.calendar_month_outlined,
                          label: tr('Date'),
                          value: trDate('MMM d, y', dueDate),
                          onTap: () async {
                            final now = DateTime.now();
                            final picked = await pickDate(
                              context,
                              initial: dueDate,
                              first: now.subtract(const Duration(days: 365)),
                              last: now.add(const Duration(days: 3650)),
                            );
                            if (picked == null) return;
                            setDialog(
                              () => dueDate = DateTime(
                                picked.year,
                                picked.month,
                                picked.day,
                                dueDate.hour,
                                dueDate.minute,
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: PickerField(
                          icon: Icons.schedule_outlined,
                          label: tr('Time'),
                          value: trTime(dueDate),
                          onTap: () async {
                            final picked = await pickTime(
                              context,
                              initial: TimeOfDay.fromDateTime(dueDate),
                              suggestions: const [
                                TimeOfDay(hour: 9, minute: 0),
                                TimeOfDay(hour: 12, minute: 0),
                                TimeOfDay(hour: 17, minute: 0),
                                TimeOfDay(hour: 23, minute: 59),
                              ],
                            );
                            if (picked == null) return;
                            setDialog(
                              () => dueDate = DateTime(
                                dueDate.year,
                                dueDate.month,
                                dueDate.day,
                                picked.hour,
                                picked.minute,
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: description,
                    minLines: 1,
                    maxLines: 3,
                    decoration: InputDecoration(
                      labelText: tr('Description (optional)'),
                      prefixIcon: const Icon(Icons.notes_outlined, size: 19),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (result == null) return;
    if (AppPreferences.instance.deadlineAlerts) {
      unawaited(NotificationService.instance.askOnce());
    }
    final error = await _controller.save(result, id: existing?.taskId);
    if (!mounted) return;
    if (error != null) {
      _notice(error);
      return;
    }
    _notice('Task saved.', success: true);
    await _load();
  }

  Future<void> _setDone(PlannerTaskModel task, bool done) async {
    try {
      await StudentStore.instance
          .collection('planner_tasks')
          .doc(task.taskId)
          .set({'isCompleted': done}, merge: true);
      if (mounted) await _load();
    } catch (_) {
      if (mounted) _notice('Could not update task.');
    }
  }

  Future<void> _showTaskDetails(PlannerTaskModel task) => showAppSheet<void>(
    context,
    title: task.title,
    subtitle: '${task.courseName} (${task.courseCode})',
    children: (sheetContext) => [
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          _chip(_typeIcon(task.taskType), tr(task.taskType), _colors.primary),
          _chip(
            Icons.flag_outlined,
            tr('{level} priority', {'level': tr(task.priority)}),
            _priorityColor(task),
          ),
          _chip(
            Icons.schedule_outlined,
            trJoin([trDate('EEE, MMM d', task.dueDate), trTime(task.dueDate)]),
            !task.isCompleted && task.dueDate.isBefore(DateTime.now())
                ? _colors.error
                : _colors.secondaryText,
          ),
        ],
      ),
      if (task.description.isNotEmpty) ...[
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: _colors.background,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: _colors.border),
          ),
          child: Text(
            task.description,
            style: TextStyle(color: _colors.text, fontSize: 13.5, height: 1.5),
          ),
        ),
      ],
      const SizedBox(height: 14),
      Material(
        color: task.isCompleted ? _colors.tint : _colors.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: _colors.border),
        ),
        child: CheckboxListTile(
          contentPadding: const EdgeInsetsDirectional.only(start: 14, end: 8),
          title: Text(
            tr('Mark as done'),
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
          value: task.isCompleted,
          onChanged: (value) {
            Navigator.pop(sheetContext);
            _setDone(task, value ?? false);
          },
        ),
      ),
      const SizedBox(height: 14),
      Row(
        children: [
          Expanded(
            child: CustomButton(
              label: tr('Delete'),
              icon: Icons.delete_outline,
              height: 48,
              isOutlined: true,
              isDanger: true,
              onPressed: () {
                Navigator.pop(sheetContext);
                _deleteTask(task);
              },
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: CustomButton(
              label: tr('Edit'),
              icon: Icons.edit_outlined,
              height: 48,
              onPressed: () {
                Navigator.pop(sheetContext);
                _openTaskForm(existing: task);
              },
            ),
          ),
        ],
      ),
    ],
  );

  IconData _typeIcon(String type) => switch (type) {
    'Exam' => Icons.school_outlined,
    'Quiz' => Icons.quiz_outlined,
    _ => Icons.assignment_outlined,
  };

  Widget _chip(IconData icon, String text, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
    decoration: BoxDecoration(
      color: color.withValues(alpha: _colors.isDark ? .16 : .09),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: color, size: 15),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            text,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    ),
  );

  Future<void> _deleteTask(PlannerTaskModel task) async {
    final confirmed = await confirmAction(
      context,
      icon: Icons.delete_outline,
      title: tr('Delete task?'),
      message: tr('Delete “{title}”?', {'title': task.title}),
      action: tr('Delete'),
      isDanger: true,
    );
    if (!confirmed) return;
    final error = await _controller.delete(task.taskId);
    if (!mounted) return;
    if (error != null) {
      _notice(error);
      return;
    }
    _notice('Task deleted.', success: true);
    await _load();
  }

  void _notice(String text, {bool success = false}) =>
      showNotice(context, text, success: success);

  BoxDecoration _cardDecoration() => BoxDecoration(
    color: _colors.surface,
    borderRadius: BorderRadius.circular(15),
    border: Border.all(color: _colors.border),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withValues(alpha: .035),
        blurRadius: 10,
        offset: const Offset(0, 3),
      ),
    ],
  );
}
