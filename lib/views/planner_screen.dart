import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../controllers/courses_controller.dart';
import '../controllers/planner_controller.dart';
import '../models/course_model.dart';
import '../models/planner_task_model.dart';
import '../theme/app_colors.dart';
import '../widgets/main_bottom_navigation.dart';

class PlannerScreen extends StatefulWidget {
  const PlannerScreen({super.key});

  @override
  State<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends State<PlannerScreen> {
  final _controller = PlannerController();
  final _coursesController = CoursesController();
  List<CourseModel> _courses = [];
  int _tab = 0;
  int _sort = 0;
  bool _loading = true;

  static const _types = ['Assignment', 'Quiz', 'Exam'];
  static const _priorities = ['High', 'Medium', 'Low'];

  @override
  void initState() {
    super.initState();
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

  String get _weekLabel {
    final start = _weekStart;
    final end = start.add(const Duration(days: 6));
    if (start.month == end.month) {
      return '${DateFormat('MMMM d').format(start)}–${DateFormat('d').format(end)}';
    }
    return '${DateFormat('MMM d').format(start)}–${DateFormat('MMM d').format(end)}';
  }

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
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _brandHeader(),
            Expanded(
              child: RefreshIndicator(
                color: AppColors.primary,
                onRefresh: _load,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                  children: [
                    const Text(
                      'ACADEMIC PLANNER',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: .8,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Planner',
                      style: TextStyle(
                        color: AppColors.primaryText,
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Manage assignments, quizzes, and exams.',
                      style: TextStyle(
                        color: AppColors.secondaryText,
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
                        const Expanded(
                          child: Text(
                            'Upcoming',
                            style: TextStyle(
                              color: AppColors.primaryText,
                              fontSize: 19,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: _toggleSort,
                          icon: const Icon(Icons.sort, size: 15),
                          label: Text(
                            _sort == 0 ? 'Most urgent first' : 'Priority first',
                          ),
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.secondaryText,
                            textStyle: const TextStyle(fontSize: 11),
                            padding: EdgeInsets.zero,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    if (_loading)
                      const Padding(
                        padding: EdgeInsets.all(30),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: AppColors.primary,
                          ),
                        ),
                      )
                    else if (_controller.errorMessage != null)
                      _empty(_controller.errorMessage!, onRetry: _load)
                    else if (_visibleTasks.isEmpty)
                      _empty(
                        'No upcoming ${_types[_tab].toLowerCase()}s yet. Add a task to get started.',
                      )
                    else
                      ..._visibleTasks.map(
                        (task) => Padding(
                          padding: const EdgeInsets.only(bottom: 9),
                          child: _taskCard(task),
                        ),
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
    decoration: const BoxDecoration(
      color: Colors.white,
      border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
    ),
    child: Row(
      children: [
        Container(
          width: 35,
          height: 35,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(11),
          ),
          child: const Icon(
            Icons.school_outlined,
            color: Colors.white,
            size: 21,
          ),
        ),
        const SizedBox(width: 9),
        const Text(
          'UniMate',
          style: TextStyle(
            color: AppColors.primaryText,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        const Text(
          ' AI',
          style: TextStyle(
            color: AppColors.primary,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xFFEEF2FF),
            borderRadius: BorderRadius.circular(18),
          ),
          child: const Row(
            children: [
              Icon(
                Icons.calendar_month_outlined,
                color: AppColors.primary,
                size: 13,
              ),
              SizedBox(width: 5),
              Text(
                'Semester 04',
                style: TextStyle(
                  color: AppColors.primary,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _weekCard() => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: const Color(0xFFEEF2FF),
      border: Border.all(color: const Color(0xFFDDE3FF)),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.calendar_month_outlined,
            color: AppColors.primary,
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
                style: const TextStyle(
                  color: AppColors.primaryText,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                '$_weekTaskCount tasks due this week',
                style: const TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 37,
          child: ElevatedButton.icon(
            onPressed: () => _openTaskForm(),
            icon: const Icon(Icons.add, size: 15),
            label: const Text('Add task', style: TextStyle(fontSize: 11)),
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
          label: const Text('Add task / exam'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.primary,
            side: const BorderSide(color: Color(0xFFDCE4F0)),
            backgroundColor: Colors.white,
          ),
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: OutlinedButton.icon(
          onPressed: () => _openLearningTools(),
          icon: const Icon(Icons.insights_outlined, size: 16),
          label: const Text('Study insights'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.primary,
            side: const BorderSide(color: Color(0xFFDCE4F0)),
            backgroundColor: Colors.white,
          ),
        ),
      ),
    ],
  );

  void _openLearningTools() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.track_changes_outlined),
              title: const Text('Weak topics'),
              onTap: () {
                Navigator.pop(sheetContext);
                context.push('/learning/weak-topics');
              },
            ),
            ListTile(
              leading: const Icon(Icons.assessment_outlined),
              title: const Text('Exam preparation report'),
              onTap: () {
                Navigator.pop(sheetContext);
                context.push('/learning/exam-report');
              },
            ),
            ListTile(
              leading: const Icon(Icons.quiz_outlined),
              title: const Text('Available practice quizzes'),
              onTap: () {
                Navigator.pop(sheetContext);
                context.push('/quiz');
              },
            ),
            ListTile(
              leading: const Icon(Icons.auto_awesome_outlined),
              title: const Text('Study Plan'),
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
      color: const Color(0xFFF0F4F8),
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
                color: active ? Colors.white : Colors.transparent,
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
                _types[index] == 'Quiz' ? 'Quizzes' : '${_types[index]}s',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: active ? AppColors.primary : AppColors.secondaryText,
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
        ? const Color(0xFFDC2626)
        : task.priority == 'Medium'
        ? const Color(0xFFB45309)
        : const Color(0xFF15803D);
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
                    ? const Color(0xFFFFEEEE)
                    : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    DateFormat('EEE').format(task.dueDate).toUpperCase(),
                    style: TextStyle(
                      color: overdue
                          ? AppColors.error
                          : AppColors.secondaryText,
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    DateFormat('d').format(task.dueDate),
                    style: TextStyle(
                      color: overdue ? AppColors.error : AppColors.primaryText,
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
                  Text(
                    task.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.primaryText,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${task.courseCode} · ${DateFormat('EEE').format(task.dueDate)}, ${task.dueTime}${overdue ? ' · Overdue' : ''}',
                    style: TextStyle(
                      color: overdue
                          ? AppColors.error
                          : AppColors.secondaryText,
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
                task.priority,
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
          style: const TextStyle(color: AppColors.secondaryText, fontSize: 12),
        ),
        if (onRetry != null)
          TextButton(onPressed: onRetry, child: const Text('Try again')),
      ],
    ),
  );

  void _toggleSort() => setState(() => _sort = (_sort + 1) % 2);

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
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialog) => AlertDialog(
          backgroundColor: Colors.white,
          title: Text(existing == null ? 'Add Task / Exam' : 'Edit task'),
          content: SizedBox(
            width: 360,
            child: SingleChildScrollView(
              child: Form(
                key: form,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'NEW PLANNER ITEM',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Set a deadline and keep everything in one place.',
                        style: TextStyle(
                          color: AppColors.secondaryText,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SegmentedButton<bool>(
                      segments: const [
                        ButtonSegment(value: false, label: Text('Task')),
                        ButtonSegment(value: true, label: Text('Exam')),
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
                      decoration: const InputDecoration(labelText: 'Title'),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Enter a title.'
                          : null,
                    ),
                    const SizedBox(height: 10),
                    if (!isExam)
                      DropdownButtonFormField<String>(
                        initialValue: type == 'Quiz' ? 'Quiz' : 'Assignment',
                        decoration: const InputDecoration(
                          labelText: 'Task type',
                        ),
                        items: const ['Assignment', 'Quiz']
                            .map(
                              (value) => DropdownMenuItem(
                                value: value,
                                child: Text(value),
                              ),
                            )
                            .toList(),
                        onChanged: (value) =>
                            setDialog(() => type = value ?? type),
                      ),
                    if (!isExam) const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: courseId,
                      decoration: const InputDecoration(labelText: 'Course'),
                      items: _courses
                          .map(
                            (course) => DropdownMenuItem(
                              value: course.courseId,
                              child: Text(
                                '${course.courseName} · ${course.courseCode}',
                                overflow: TextOverflow.ellipsis,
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
                      decoration: const InputDecoration(
                        labelText: 'Description (optional)',
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextButton.icon(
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
                            label: Text(DateFormat('MMM d, y').format(dueDate)),
                          ),
                        ),
                        Expanded(
                          child: TextButton.icon(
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
                                  dueTime = picked.format(context);
                                  dueDate = DateTime(
                                    dueDate.year,
                                    dueDate.month,
                                    dueDate.day,
                                    picked.hour,
                                    picked.minute,
                                  );
                                });
                              }
                            },
                            icon: const Icon(Icons.schedule_outlined),
                            label: Text(dueTime),
                          ),
                        ),
                      ],
                    ),
                    DropdownButtonFormField<String>(
                      initialValue: priority,
                      decoration: const InputDecoration(labelText: 'Priority'),
                      items: _priorities
                          .map(
                            (value) => DropdownMenuItem(
                              value: value,
                              child: Text(value),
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
              child: const Text('Cancel'),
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
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    title.dispose();
    description.dispose();
    if (result == null) return;
    final error = await _controller.save(result, id: existing?.taskId);
    if (!mounted) return;
    if (error != null) {
      _notice(error);
      return;
    }
    _notice('Task saved.');
    await _load();
  }

  Future<void> _showTaskDetails(PlannerTaskModel task) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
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
                '${task.taskType} · ${task.courseName} (${task.courseCode})',
              ),
              Text(
                '${DateFormat('EEEE, MMM d').format(task.dueDate)} · ${task.dueTime} · ${task.priority} priority',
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
                    label: const Text('Edit'),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      Navigator.pop(sheetContext);
                      _deleteTask(task);
                    },
                    icon: const Icon(
                      Icons.delete_outline,
                      color: AppColors.error,
                    ),
                    label: const Text(
                      'Delete',
                      style: TextStyle(color: AppColors.error),
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => Navigator.pop(sheetContext),
                    child: const Text('Close'),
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
        backgroundColor: Colors.white,
        title: const Text('Delete task?'),
        content: Text('Delete “${task.title}”?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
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
    await _load();
  }

  void _notice(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  BoxDecoration _cardDecoration() => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(15),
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
