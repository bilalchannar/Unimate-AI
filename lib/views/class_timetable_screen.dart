import '../services/course_service.dart';
import '../services/planner_service.dart';
import '../models/planner_task_model.dart';
import '../models/course_model.dart';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../theme/app_colors.dart';
import '../widgets/main_bottom_navigation.dart';

class ClassTimetableScreen extends StatefulWidget {
  const ClassTimetableScreen({super.key});

  @override
  State<ClassTimetableScreen> createState() => _ClassTimetableScreenState();
}

class _ClassTimetableScreenState extends State<ClassTimetableScreen> {
  late DateTime _selectedDate;
  final service = PlannerService();
  List<PlannerTaskModel> classes = [];
  String? error;
  Future<void> refresh() async {
    try {
      classes = (await service.getTasks())
          .where((t) => t.taskType == 'Class')
          .toList();
      error = null;
    } catch (_) {
      error = 'Could not load classes. Tap to retry.';
    }
    if (mounted) setState(() {});
  }

  Future<void> add() async {
    try {
      final courses = await CourseService().getCourses();
      if (!mounted) return;
      if (courses.isEmpty) throw StateError('Add a course first.');
      final course = await showModalBottomSheet<CourseModel>(
        context: context,
        builder: (ctx) => SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              for (final c in courses)
                ListTile(
                  title: Text(c.courseName),
                  onTap: () => Navigator.pop(ctx, c),
                ),
            ],
          ),
        ),
      );
      if (course == null || !mounted) return;
      final time = await showTimePicker(
        context: context,
        initialTime: const TimeOfDay(hour: 9, minute: 0),
        helpText: 'Class start · 60 minutes',
      );
      if (time == null || !mounted) return;
      final day = _selectedDate;
      final start = DateTime(
        day.year,
        day.month,
        day.day,
        time.hour,
        time.minute,
      );
      if (classes.any((t) => t.dueDate.difference(start).inMinutes.abs() < 60)) {
        throw StateError('Another class overlaps this hour.');
      }
      await service.saveTask(
        PlannerTaskModel(
          taskId: '',
          title: course.courseName,
          description: course.instructor,
          taskType: 'Class',
          courseId: course.courseId,
          courseCode: course.courseCode,
          courseName: course.courseName,
          dueDate: start,
          dueTime: time.format(context),
          priority: 'Medium',
        ),
      );
      await refresh();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e is StateError ? e.message : 'Could not schedule class.',
            ),
          ),
        );
      }
    }
  }

  Future<void> remove(PlannerTaskModel t) async {
    if (await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text('Remove ${t.title} at ${t.dueTime}?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Remove'),
              ),
            ],
          ),
        ) !=
        true) {
      return;
    }
    try {
      await service.deleteTask(t.taskId);
      await refresh();
    } catch (_) {
      if (mounted) setState(() => error = 'Delete failed. Tap to reload.');
    }
  }

  @override
  void initState() {
    super.initState();
    refresh();
    final today = DateTime.now();
    _selectedDate = DateTime(today.year, today.month, today.day);
  }

  DateTime get _monday {
    final date = _selectedDate;
    return date.subtract(Duration(days: date.weekday - DateTime.monday));
  }

  @override
  Widget build(BuildContext context) {
    final today = classes
        .where((t) => DateUtils.isSameDay(t.dueDate, _selectedDate))
        .toList();
    final days = List.generate(
      7,
      (index) => _monday.add(Duration(days: index)),
    );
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
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(24, 25, 24, 22),
                    children: [
                      const Text(
                        'YOUR WEEK',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: .15,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Class timetable',
                              style: TextStyle(
                                color: AppColors.primaryText,
                                fontSize: 27,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: _chooseDate,
                            icon: const Icon(
                              Icons.calendar_month_outlined,
                              color: AppColors.primaryText,
                            ),
                            style: IconButton.styleFrom(
                              backgroundColor: Colors.white,
                              side: const BorderSide(color: Color(0xFFDCE4F0)),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(13),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const Text(
                        'Keep your week on track.',
                        style: TextStyle(
                          color: AppColors.secondaryText,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 23),
                      Row(
                        children: days.map((day) {
                          final selected = DateUtils.isSameDay(
                            day,
                            _selectedDate,
                          );
                          return Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(right: 5),
                              child: InkWell(
                                onTap: () =>
                                    setState(() => _selectedDate = day),
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  height: 61,
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? AppColors.primary
                                        : Colors.white,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: selected
                                          ? AppColors.primary
                                          : const Color(0xFFDCE4F0),
                                    ),
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        DateFormat('E').format(day),
                                        style: TextStyle(
                                          color: selected
                                              ? Colors.white
                                              : AppColors.secondaryText,
                                          fontSize: 10,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        DateFormat('d').format(day),
                                        style: TextStyle(
                                          color: selected
                                              ? Colors.white
                                              : AppColors.primaryText,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 27),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              DateFormat('EEEE, MMMM d').format(_selectedDate),
                              style: const TextStyle(
                                color: AppColors.primaryText,
                                fontSize: 19,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Text('${today.length} classes'),
                        ],
                      ),
                      if (error != null)
                        TextButton(onPressed: refresh, child: Text(error!))
                      else if (today.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(18),
                          child: Text('No classes scheduled for this day.'),
                        ),
                      for (final t in today)
                        Container(
                          decoration: _cardDecoration(),
                          margin: const EdgeInsets.symmetric(vertical: 6),
                          child: ListTile(
                            title: Text(t.title),
                            subtitle: Text(
                              '${t.courseCode} · ${t.dueTime} · 60 min\n${t.description}',
                            ),
                            trailing: IconButton(
                              onPressed: () => remove(t),
                              icon: const Icon(Icons.delete_outline),
                            ),
                          ),
                        ),
                      OutlinedButton.icon(
                        onPressed: add,
                        icon: const Icon(Icons.add),
                        label: const Text('Schedule class'),
                      ),
                    ],
                  ),
                ),
                const MainBottomNavigation(selectedIndex: 2),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _chooseDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: Theme.of(context).colorScheme
              .copyWith(primary: AppColors.primary),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(
        () => _selectedDate = DateTime(picked.year, picked.month, picked.day),
      );
    }
  }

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
