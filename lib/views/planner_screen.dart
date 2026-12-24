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
                      _empty(tr(_controller.errorMessage!), onRetry: _load)
                    else if (_visibleTasks.isEmpty)
                      _empty(
                        tr(
                          'No upcoming {items} yet. Add a task to get started.',
                          {'items': tr(_typeLabels[_tab]).toLowerCase()},
                        ),
                      )
                    else
                      ..._visibleTasks.map(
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
                              ListTile(
                                title: Text(t.title),
                                subtitle: Text(t.courseCode),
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

  Widget _learningTools() => Row(
    children: [
      Expanded(
        child: OutlinedButton.icon(
          onPressed: () => _openTaskForm(),
          icon: const Icon(Icons.add, size: 16),
          label: Text(tr('Add task / exam')),
          style: OutlinedButton.styleFrom(
            foregroundColor: _colors.primary,
            side: BorderSide(color: _colors.border),
            backgroundColor: _colors.surface,
          ),
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: OutlinedButton.icon(
          onPressed: () => _openLearningTools(),
          icon: const Icon(Icons.insights_outlined, size: 16),
          label: Text(tr('Study insights')),
          style: OutlinedButton.styleFrom(
            foregroundColor: _colors.primary,
            side: BorderSide(color: _colors.border),
            backgroundColor: _colors.surface,
          ),
        ),
      ),
    ],
  );

  void _openLearningTools() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: _colors.surface,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.track_changes_outlined),
              title: Text(tr('Weak topics')),
              onTap: () {
                Navigator.pop(sheetContext);
                context.push('/learning/weak-topics');
              },
            ),
            ListTile(
              leading: const Icon(Icons.assessment_outlined),
              title: Text(tr('Exam preparation report')),
              onTap: () {
                Navigator.pop(sheetContext);
                context.push('/learning/exam-report');
              },
            ),
            ListTile(
              leading: const Icon(Icons.quiz_outlined),
              title: Text(tr('Available practice quizzes')),
              onTap: () {
                Navigator.pop(sheetContext);
                context.push('/quiz');
              },
            ),
            ListTile(
              leading: const Icon(Icons.auto_awesome_outlined),
              title: Text(tr('Study Plan')),
              onTap: () {
                Navigator.pop(sheetContext);
                context.push('/study-plan');
              },
            ),
          ],
        ),
      ),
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

  Widget _taskCard(PlannerTaskModel task) {
    final overdue = task.dueDate.isBefore(DateTime.now());
    final priorityColor = task.priority == 'High'
        ? _colors.pick(0xFFDC2626, 0xFFF87171)
        : task.priority == 'Medium'
        ? _colors.pick(0xFFB45309, 0xFFFBBF24)
        : _colors.pick(0xFF15803D, 0xFF4ADE80);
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

  Widget _empty(String text, {VoidCallback? onRetry}) => Container(
    padding: const EdgeInsets.all(24),
    alignment: Alignment.center,
    decoration: _cardDecoration(),
    child: Column(
      children: [
        Text(
          text,
          textAlign: TextAlign.center,
          style: TextStyle(color: _colors.secondaryText, fontSize: 12),
        ),
        if (onRetry != null)
          TextButton(onPressed: onRetry, child: Text(tr('Try again'))),
      ],
    ),
  );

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
    var dueTime = existing?.dueTime ?? '11:59 PM';
    var priority = existing?.priority ?? 'Medium';
    final result = await showDialog<PlannerTaskModel>(
      context: context,
      builder: (dialogContext) => ControllerScope(
        controllers: [title, description],
        child: StatefulBuilder(
          builder: (context, setDialog) => AlertDialog(
            backgroundColor: _colors.surface,
            title: Text(
              existing == null ? tr('Add Task / Exam') : tr('Edit task'),
            ),
            scrollable: true,
            content: SizedBox(
              width: 360,
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: 24),
                child: Form(
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  key: form,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          existing == null
                              ? tr('NEW PLANNER ITEM')
                              : tr('EDIT PLANNER ITEM'),
                          style: TextStyle(
                            color: _colors.primary,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          tr(
                            'Set a deadline and keep everything in one place.',
                          ),
                          style: TextStyle(
                            color: _colors.secondaryText,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SegmentedButton<bool>(
                        segments: [
                          ButtonSegment(value: false, label: Text(tr('Task'))),
                          ButtonSegment(value: true, label: Text(tr('Exam'))),
                        ],
                        selected: {isExam},
                        onSelectionChanged: (value) => setDialog(() {
                          isExam = value.first;
                          type = isExam ? 'Exam' : 'Assignment';
                        }),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: title,
                        decoration: InputDecoration(labelText: tr('Title')),
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                            ? tr('Enter a title.')
                            : null,
                      ),
                      const SizedBox(height: 10),
                      if (!isExam)
                        DropdownButtonFormField<String>(
                          initialValue: type == 'Quiz' ? 'Quiz' : 'Assignment',
                          decoration: InputDecoration(
                            labelText: tr('Task type'),
                          ),
                          items: const ['Assignment', 'Quiz']
                              .map(
                                (value) => DropdownMenuItem(
                                  value: value,
                                  child: Text(tr(value)),
                                ),
                              )
                              .toList(),
                          onChanged: (value) =>
                              setDialog(() => type = value ?? type),
                        ),
                      if (!isExam) const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        initialValue: courseId,
                        isExpanded: true,
                        decoration: InputDecoration(labelText: tr('Course')),
                        items: _courses
                            .map(
                              (course) => DropdownMenuItem(
                                value: course.courseId,
                                child: NameText(
                                  '${course.courseName} · ${course.courseCode}',
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (value) =>
                            setDialog(() => courseId = value ?? courseId),
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: description,
                        decoration: InputDecoration(
                          labelText: tr('Description (optional)'),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: [
                          TextButton.icon(
                            onPressed: () async {
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: dueDate,
                                firstDate: DateTime.now().subtract(
                                  const Duration(days: 365),
                                ),
                                lastDate: DateTime.now().add(
                                  const Duration(days: 3650),
                                ),
                              );
                              if (picked != null) {
                                setDialog(
                                  () => dueDate = DateTime(
                                    picked.year,
                                    picked.month,
                                    picked.day,
                                    dueDate.hour,
                                    dueDate.minute,
                                  ),
                                );
                              }
                            },
                            icon: const Icon(Icons.calendar_month_outlined),
                            label: Text(trDate('MMM d, y', dueDate)),
                          ),
                          TextButton.icon(
                            onPressed: () async {
                              final picked = await showTimePicker(
                                context: context,
                                initialTime: TimeOfDay(
                                  hour: dueDate.hour,
                                  minute: dueDate.minute,
                                ),
                              );
                              if (picked != null) {
                                setDialog(() {
                                  dueDate = DateTime(
                                    dueDate.year,
                                    dueDate.month,
                                    dueDate.day,
                                    picked.hour,
                                    picked.minute,
                                  );
                                  dueTime = DateFormat('h:mm a')
                                      .format(dueDate);
                                });
                              }
                            },
                            icon: const Icon(Icons.schedule_outlined),
                            label: Text(trTime(dueDate)),
                          ),
                        ],
                      ),
                      DropdownButtonFormField<String>(
                        initialValue: priority,
                        decoration: InputDecoration(labelText: tr('Priority')),
                        items: _priorities
                            .map(
                              (value) => DropdownMenuItem(
                                value: value,
                                child: Text(tr(value)),
                              ),
                            )
                            .toList(),
                        onChanged: (value) =>
                            setDialog(() => priority = value ?? priority),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: Text(tr('Cancel')),
              ),
              FilledButton(
                onPressed: () {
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
                      dueTime: dueTime,
                      priority: priority,
                      isCompleted: existing?.isCompleted ?? false,
                    ),
                  );
                },
                child: Text(tr('Save')),
              ),
            ],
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

  Future<void> _showTaskDetails(PlannerTaskModel task) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: _colors.surface,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                task.title,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                trJoin([
                  tr(task.taskType),
                  '${task.courseName} (${task.courseCode})',
                ]),
              ),
              Text(
                trJoin([
                  trDate('EEEE, MMM d', task.dueDate),
                  trTime(task.dueDate),
                  tr('{level} priority', {'level': tr(task.priority)}),
                ]),
              ),
              CheckboxListTile(
                title: Text(tr('Mark as done')),
                value: task.isCompleted,
                onChanged: (value) async {
                  Navigator.pop(sheetContext);
                  try {
                    await StudentStore.instance
                        .collection('planner_tasks')
                        .doc(task.taskId)
                        .set({'isCompleted': value}, merge: true);
                    if (mounted) await _load();
                  } catch (_) {
                    if (mounted) _notice('Could not update task.');
                  }
                },
              ),
              if (task.description.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(task.description),
                ),
              const SizedBox(height: 14),
              Row(
                children: [
                  TextButton.icon(
                    onPressed: () {
                      Navigator.pop(sheetContext);
                      _openTaskForm(existing: task);
                    },
                    icon: const Icon(Icons.edit_outlined),
                    label: Text(tr('Edit')),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      Navigator.pop(sheetContext);
                      _deleteTask(task);
                    },
                    icon: Icon(Icons.delete_outline, color: _colors.error),
                    label: Text(
                      tr('Delete'),
                      style: TextStyle(color: _colors.error),
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => Navigator.pop(sheetContext),
                    child: Text(tr('Close')),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _deleteTask(PlannerTaskModel task) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _colors.surface,
        title: Text(tr('Delete task?')),
        content: Text(tr('Delete “{title}”?', {'title': task.title})),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(tr('Cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(tr('Delete')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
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
