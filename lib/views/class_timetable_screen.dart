import '../l10n/tr.dart';
import '../widgets/app_notice.dart';
import '../widgets/unimate_logo.dart';
import '../services/course_service.dart';
import '../services/planner_service.dart';
import '../models/planner_task_model.dart';
import '../models/course_model.dart';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../theme/app_colors.dart';
import '../theme/app_palette.dart';
import '../widgets/main_bottom_navigation.dart';
import '../widgets/name_text.dart';
import '../widgets/app_dialog.dart';
import '../widgets/app_dropdown.dart';
import '../widgets/app_pickers.dart';
import '../widgets/custom_button.dart';
import '../widgets/empty_state_widget.dart';

class ClassTimetableScreen extends StatefulWidget {
  const ClassTimetableScreen({super.key});

  @override
  State<ClassTimetableScreen> createState() => _ClassTimetableScreenState();
}

class _ClassTimetableScreenState extends State<ClassTimetableScreen> {
  AppPalette get _colors => AppPalette.of(context);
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
      error = tr('Could not load classes. Tap to retry.');
    }
    if (mounted) setState(() {});
  }

  /// [editing] is the class as saved, not one of its weekly occurrences.
  Future<void> add([PlannerTaskModel? editing]) async {
    try {
      final courses = await CourseService().getCourses();
      if (!mounted) return;
      if (courses.isEmpty) throw StateError('Add a course first.');
      final saved = await showDialog<PlannerTaskModel>(
        context: context,
        builder: (_) =>
            _ClassForm(courses: courses, day: _selectedDate, editing: editing),
      );
      if (saved == null || !mounted) return;
      if (classes.any(
        (other) => other.taskId != editing?.taskId && saved.overlaps(other),
      )) {
        throw StateError('Another class overlaps this hour.');
      }
      await service.saveTask(saved, existingId: editing?.taskId);
      if (mounted) {
        showNotice(
          context,
          editing == null ? 'Class scheduled.' : 'Class updated.',
          success: true,
        );
      }
      await refresh();
    } catch (e) {
      if (mounted) {
        showNotice(
          context,
          e is StateError ? e.message : 'Could not schedule class.',
        );
      }
    }
  }

  Future<void> remove(PlannerTaskModel lesson) async {
    final weekly = lesson.repeatsWeekly;
    final everyWeek = await showDialog<bool>(
      context: context,
      builder: (context) => QuestionDialog(
        icon: Icons.event_busy_outlined,
        title: tr('Remove {title} at {time}?', {
          'title': lesson.title,
          'time': trTime(lesson.dueDate),
        }),
        message: tr(
          weekly
              ? 'This class repeats every week.'
              : 'It will be removed from your timetable.',
        ),
        isDanger: true,
        buttons: Column(
          children: [
            CustomButton(
              label: tr(weekly ? 'Every week' : 'Remove'),
              height: 48,
              isDanger: true,
              onPressed: () => Navigator.pop(context, true),
            ),
            const SizedBox(height: 9),
            if (weekly) ...[
              CustomButton(
                label: tr('Only this day'),
                height: 48,
                isOutlined: true,
                isDanger: true,
                onPressed: () => Navigator.pop(context, false),
              ),
              const SizedBox(height: 9),
            ],
            CustomButton(
              label: tr('Cancel'),
              height: 48,
              isOutlined: true,
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
    if (everyWeek == null) return;
    try {
      if (everyWeek) {
        await service.deleteTask(lesson.taskId);
      } else {
        await service.saveTask(
          lesson.copyWith(
            skippedDays: [
              ...lesson.skippedDays,
              PlannerTaskModel.dayKey(_selectedDate),
            ],
          ),
          existingId: lesson.taskId,
        );
      }
      if (mounted) showNotice(context, 'Class removed.', success: true);
      await refresh();
    } catch (_) {
      if (mounted) setState(() => error = tr('Delete failed. Tap to reload.'));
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
    final today = [
      for (final lesson in classes)
        if (lesson.startOn(_selectedDate) != null) lesson,
    ];
    today.sort(
      (a, b) => a.startOn(_selectedDate)!.compareTo(b.startOn(_selectedDate)!),
    );
    final days = List.generate(
      7,
      (index) => _monday.add(Duration(days: index)),
    );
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
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(24, 25, 24, 22),
                    children: [
                      Text(
                        tr('YOUR WEEK'),
                        style: TextStyle(
                          color: _colors.primary,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: trSpacing(.15),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              tr('Class timetable'),
                              style: TextStyle(
                                color: _colors.text,
                                fontSize: 27,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: tr('Choose a date'),
                            onPressed: _chooseDate,
                            icon: Icon(
                              Icons.calendar_month_outlined,
                              color: _colors.text,
                            ),
                            style: IconButton.styleFrom(
                              backgroundColor: _colors.surface,
                              side: BorderSide(color: _colors.border),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(13),
                              ),
                            ),
                          ),
                        ],
                      ),
                      Text(
                        tr('Keep your week on track.'),
                        style: TextStyle(
                          color: _colors.secondaryText,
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
                              padding: const EdgeInsetsDirectional.only(end: 5),
                              child: InkWell(
                                onTap: () =>
                                    setState(() => _selectedDate = day),
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  height: 61,
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? AppColors.primary
                                        : _colors.surface,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: selected
                                          ? _colors.primary
                                          : _colors.border,
                                    ),
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        trDate('E', day),
                                        style: TextStyle(
                                          color: selected
                                              ? Colors.white
                                              : _colors.secondaryText,
                                          fontSize: 10,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        trDate('d', day),
                                        style: TextStyle(
                                          color: selected
                                              ? Colors.white
                                              : _colors.text,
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
                              trDate('EEEE, MMMM d', _selectedDate),
                              style: TextStyle(
                                color: _colors.text,
                                fontSize: 19,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Text(
                            trCount(today.length, '{n} class', '{n} classes'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (error != null)
                        EmptyStateWidget.failed(
                          message: error!,
                          onRetry: refresh,
                        )
                      else if (today.isEmpty)
                        EmptyStateWidget(
                          icon: Icons.event_available_outlined,
                          message: tr('No classes scheduled for this day.'),
                        ),
                      for (final lesson in today) _classCard(lesson),
                      const SizedBox(height: 14),
                      CustomButton(
                        label: tr('Schedule class'),
                        icon: Icons.add,
                        onPressed: () => add(),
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

  Widget _classCard(PlannerTaskModel lesson) => Container(
    decoration: _cardDecoration(),
    margin: const EdgeInsets.symmetric(vertical: 5),
    padding: const EdgeInsetsDirectional.fromSTEB(11, 11, 4, 11),
    child: Row(
      children: [
        Container(
          width: 74,
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 5),
          decoration: BoxDecoration(
            color: _colors.tint,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              FittedBox(
                child: Text(
                  trTime(lesson.dueDate),
                  style: TextStyle(
                    color: _colors.primary,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                tr('60 min'),
                style: TextStyle(color: _colors.secondaryText, fontSize: 11),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              NameText(
                lesson.title,
                maxLines: 3,
                style: TextStyle(
                  color: _colors.text,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                trJoin([
                  lesson.courseCode,
                  if (lesson.description.isNotEmpty) lesson.description,
                ]),
                style: TextStyle(color: _colors.secondaryText, fontSize: 12),
              ),
              if (lesson.repeatsWeekly)
                Padding(
                  padding: const EdgeInsets.only(top: 5),
                  child: Row(
                    children: [
                      Icon(
                        Icons.repeat_rounded,
                        color: _colors.primary,
                        size: 13,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          tr('Every week'),
                          style: TextStyle(
                            color: _colors.primary,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        IconButton(
          tooltip: tr('Edit class'),
          visualDensity: VisualDensity.compact,
          onPressed: () => add(lesson),
          icon: Icon(
            Icons.edit_outlined,
            size: 20,
            color: _colors.secondaryText,
          ),
        ),
        IconButton(
          tooltip: tr('Delete class'),
          visualDensity: VisualDensity.compact,
          onPressed: () => remove(lesson),
          icon: Icon(Icons.delete_outline, size: 20, color: _colors.error),
        ),
      ],
    ),
  );

  Future<void> _chooseDate() async {
    final picked = await pickDate(
      context,
      initial: _selectedDate,
      first: DateTime(2020),
      last: DateTime(2035),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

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

class _ClassForm extends StatefulWidget {
  const _ClassForm({required this.courses, required this.day, this.editing});
  final List<CourseModel> courses;
  final DateTime day;
  final PlannerTaskModel? editing;

  @override
  State<_ClassForm> createState() => _ClassFormState();
}

class _ClassFormState extends State<_ClassForm> {
  late CourseModel _course = widget.courses.firstWhere(
    (course) => course.courseId == widget.editing?.courseId,
    orElse: () => widget.courses.first,
  );
  late TimeOfDay _time = widget.editing == null
      ? const TimeOfDay(hour: 9, minute: 0)
      : TimeOfDay.fromDateTime(widget.editing!.dueDate);
  late bool _weekly = widget.editing?.repeatsWeekly ?? true;

  DateTime get _start {
    // A series keeps its first day. Anything else takes place on this day.
    final editing = widget.editing;
    final day = _weekly && editing != null && editing.repeatsWeekly
        ? editing.dueDate
        : widget.day;
    return DateTime(day.year, day.month, day.day, _time.hour, _time.minute);
  }

  Future<void> _pickTime() async {
    final picked = await pickTime(
      context,
      initial: _time,
      subtitle: tr('Class start · 60 minutes'),
      suggestions: const [
        TimeOfDay(hour: 8, minute: 0),
        TimeOfDay(hour: 9, minute: 30),
        TimeOfDay(hour: 11, minute: 0),
        TimeOfDay(hour: 14, minute: 0),
      ],
    );
    if (picked != null) setState(() => _time = picked);
  }

  void _save() => Navigator.pop(
    context,
    PlannerTaskModel(
      taskId: widget.editing?.taskId ?? '',
      title: _course.courseName,
      description: _course.instructor,
      taskType: 'Class',
      courseId: _course.courseId,
      courseCode: _course.courseCode,
      courseName: _course.courseName,
      dueDate: _start,
      dueTime: DateFormat('h:mm a').format(_start),
      priority: 'Medium',
      repeatsWeekly: _weekly,
      skippedDays: _weekly ? widget.editing?.skippedDays ?? const [] : const [],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final colors = AppPalette.of(context);
    return AppDialog(
      icon: Icons.school_outlined,
      title: tr(widget.editing == null ? 'Schedule class' : 'Edit class'),
      subtitle: trDate('EEEE, MMMM d', widget.day),
      action: tr('Save'),
      onAction: _save,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppDropdown<CourseModel>(
            value: _course,
            options: widget.courses,
            textOf: (course) => '${course.courseName} · ${course.courseCode}',
            decoration: InputDecoration(
              labelText: tr('Course'),
              prefixIcon: const Icon(Icons.menu_book_outlined, size: 19),
            ),
            onChanged: (value) => setState(() => _course = value ?? _course),
          ),
          const SizedBox(height: 14),
          PickerField(
            icon: Icons.schedule_outlined,
            label: tr('Starts at'),
            value: tr('{day} at {time}', {
              'day': trDate(_weekly ? 'EEEE' : 'EEEE, MMM d', widget.day),
              'time': trTime(_start),
            }),
            onTap: _pickTime,
          ),
          const SizedBox(height: 14),
          Material(
            color: _weekly ? colors.tint : colors.background,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(
                color: _weekly ? colors.tintBorder : colors.border,
              ),
            ),
            child: SwitchListTile(
              contentPadding: const EdgeInsetsDirectional.only(
                start: 14,
                end: 8,
              ),
              secondary: Icon(Icons.repeat_rounded, color: colors.primary),
              title: Text(
                tr('Repeat every week'),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              value: _weekly,
              onChanged: (value) => setState(() => _weekly = value),
            ),
          ),
          if (widget.editing?.repeatsWeekly ?? false)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                tr(
                  _weekly
                      ? 'Changes apply to every week.'
                      : 'Only this day stays. The other weeks are removed.',
                ),
                style: TextStyle(color: colors.secondaryText, fontSize: 12.5),
              ),
            ),
        ],
      ),
    );
  }
}
