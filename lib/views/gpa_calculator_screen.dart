import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../controllers/courses_controller.dart';
import '../controllers/auth_controller.dart';
import '../models/course_model.dart';
import '../models/gpa_course_model.dart';
import '../routes/app_routes.dart';
import '../services/academic_record_service.dart';

import '../widgets/academic_header.dart';
import '../widgets/main_bottom_navigation.dart';

class GpaCalculatorScreen extends StatefulWidget {
  const GpaCalculatorScreen({super.key});
  @override
  State<GpaCalculatorScreen> createState() => _GpaCalculatorScreenState();
}

class _GpaCalculatorScreenState extends State<GpaCalculatorScreen> {
  final _coursesController = CoursesController();
  final _recordService = AcademicRecordService();
  List<CourseModel> _courses = [];
  final Map<String, String> _grades = {};
  final Map<String, int> _credits = {};
  Set<String> _excluded = {};
  double? _previousCgpa;
  int _previousCredits = 0;
  String _semester = '';
  bool _loading = true;
  bool _saving = false;
  String? _error;

  ColorScheme get _colors => Theme.of(context).colorScheme;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    await _coursesController.load();
    try {
      final values = await _recordService.load();
      _courses = _coursesController.courses;
      final profile = await AuthController().loadCurrentStudentProfile();
      _grades
        ..clear()
        ..addAll(
          (values['grades'] as Map<String, dynamic>? ?? {}).map(
            (key, value) => MapEntry(key, value.toString()),
          ),
        );
      _credits
        ..clear()
        ..addAll(
          (values['creditHours'] as Map<String, dynamic>? ?? {}).map(
            (key, value) => MapEntry(key, (value as num).toInt()),
          ),
        );
      _excluded = (values['excludedCourseIds'] as List<dynamic>? ?? const [])
          .map((value) => value.toString())
          .toSet();
      _previousCgpa = (values['previousCgpa'] as num?)?.toDouble();
      _previousCredits = (values['previousCreditHours'] as num?)?.toInt() ?? 0;
      _semester = profile?.currentSemester ?? '';
    } catch (_) {
      _error = 'Academic data could not be loaded. Check your connection and try again.';
    }
    if (_coursesController.errorMessage != null) {
      _error = _coursesController.errorMessage;
    }
    if (mounted) setState(() => _loading = false);
  }

  List<GpaCourseModel> get _entries => _courses
      .where((course) => !_excluded.contains(course.courseId))
      .map(
        (course) => GpaCourseModel(
          course: course,
          grade: _grades[course.courseId],
          creditHours: _credits[course.courseId] ?? course.creditHours,
        ),
      )
      .toList();
  int get _semesterCredits => _entries
      .where((item) => item.gradePoints != null && item.creditHours > 0)
      .fold(0, (sum, item) => sum + item.creditHours);
  double? get _semesterGpa => calculateSemesterGpa(_entries);
  double? get _estimatedCgpa => calculateEstimatedCgpa(
    previousCgpa: _previousCgpa,
    previousCreditHours: _previousCredits,
    semesterGpa: _semesterGpa,
    semesterCreditHours: _semesterCredits,
  );

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await _recordService.save({
        'gradingScale': '4.0',
        'semester': _semester,
        'grades': _grades,
        'creditHours': _credits,
        'excludedCourseIds': _excluded.toList(),
        'previousCgpa': _previousCgpa,
        'previousCreditHours': _previousCredits,
        'semesterGpa': _semesterGpa,
        'estimatedCgpa': _estimatedCgpa,
      });
    } catch (_) {
      if (mounted) {
        _message('Could not save your academic record. Check your connection.');
      }
    }
    if (mounted) setState(() => _saving = false);
  }

  Future<void> _setGrade(String id, String? grade) async {
    setState(() {
      if (grade == null) {
        _grades.remove(id);
      } else {
        _grades[id] = grade;
      }
    });
    await _save();
  }

  Future<void> _setCredits(String id, int? value) async {
    if (value == null) return;
    setState(() => _credits[id] = value);
    await _save();
  }

  Future<void> _addCourse() async {
    final excluded = _courses
        .where((item) => _excluded.contains(item.courseId))
        .toList();
    if (excluded.isEmpty) {
      final added = await context.push<bool>(AppRoutes.addCourse);
      if (added == true) await _load();
      return;
    }
    final course = await showModalBottomSheet<CourseModel>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.all(18),
          children: [
            const Text(
              'Add a course to GPA',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            ...excluded.map(
              (item) => ListTile(
                title: Text(item.courseName),
                subtitle: Text(item.courseCode),
                onTap: () => Navigator.pop(context, item),
              ),
            ),
          ],
        ),
      ),
    );
    if (course == null) return;
    setState(() => _excluded.remove(course.courseId));
    await _save();
  }

  Future<void> _editPreviousRecord() async {
    final cgpa = TextEditingController(text: _previousCgpa?.toString() ?? '');
    final credits = TextEditingController(
      text: _previousCgpa == null ? '' : _previousCredits.toString(),
    );
    final form = GlobalKey<FormState>();
    final result = await showDialog<(double?, int)?>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Previous academic record'),
        content: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: cgpa,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Previous CGPA (0.00–4.00)',
                ),
                validator: (value) {
                  final number = double.tryParse(value ?? '');
                  if (number == null ||
                      !number.isFinite ||
                      number < 0 ||
                      number > 4) {
                    return 'Enter a value from 0 to 4.';
                  }
                  return null;
                },
              ),
              TextFormField(
                controller: credits,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Completed credit hours',
                ),
                validator: (value) {
                  final number = int.tryParse(value ?? '');
                  if (number == null || number < 0 || number > 300) {
                    return 'Enter 0–300 hours.';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              if (form.currentState!.validate()) {
                Navigator.pop(context, (
                  double.parse(cgpa.text),
                  int.parse(credits.text),
                ));
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      cgpa.dispose();
      credits.dispose();
    });
    if (!mounted) return;
    if (result == null) return;
    setState(() {
      _previousCgpa = result.$1;
      _previousCredits = result.$2;
    });
    await _save();
  }

  Future<void> _removeCourse(CourseModel course) async {
    setState(() {
      _excluded.add(course.courseId);
      _grades.remove(course.courseId);
      _credits.remove(course.courseId);
    });
    await _save();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Theme.of(context).scaffoldBackgroundColor,
    body: SafeArea(
      bottom: false,
      child: Column(
        children: [
          AcademicHeader(semester: _semester),
          Expanded(
            child: _loading
                ? Center(
                    child: CircularProgressIndicator(color: _colors.primary),
                  )
                : _error != null
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error!, textAlign: TextAlign.center),
                        TextButton(onPressed: _load, child: Text('Try again')),
                      ],
                    ),
                  )
                : ListView(
                    padding: EdgeInsets.fromLTRB(20, 13, 20, 18),
                    children: [
                      Text('ACADEMIC TOOLS', style: _eyebrow),
                      SizedBox(height: 4),
                      Text('GPA / CGPA Calculator', style: _title),
                      SizedBox(height: 2),
                      Text(
                        'Estimate how this semester affects your CGPA.',
                        style: _subtitle,
                      ),
                      SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: _summaryCard(
                              Icons.trending_up,
                              'Semester GPA',
                              _semesterGpa,
                              '$_semesterCredits semester credits',
                            ),
                          ),
                          SizedBox(width: 8),
                          Expanded(
                            child: _summaryCard(
                              Icons.layers_outlined,
                              'Estimated CGPA',
                              _estimatedCgpa,
                              '${_previousCredits + _semesterCredits} cumulative credits',
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 15),
                      Row(
                        children: [
                          Expanded(
                            child: Text('Semester courses', style: _section),
                          ),
                          if (_saving)
                            Padding(
                              padding: EdgeInsets.only(right: 8),
                              child: SizedBox(
                                width: 12,
                                height: 12,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: _colors.primary,
                                ),
                              ),
                            ),
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: _colors.surfaceContainer,
                              borderRadius: BorderRadius.all(
                                Radius.circular(9),
                              ),
                            ),
                            child: Text(
                              '4.0 scale',
                              style: TextStyle(
                                color: _colors.onSurfaceVariant,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 8),
                      _courseList(),
                      SizedBox(height: 8),
                      SizedBox(
                        height: 42,
                        child: OutlinedButton.icon(
                          onPressed: _addCourse,
                          icon: Icon(Icons.add, size: 17),
                          label: Text('Add course'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: _colors.primary,
                            side: BorderSide(color: Color(0xFFC7D2FE)),
                            backgroundColor: _colors.surface,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: 12),
                      _previousCard(),
                    ],
                  ),
          ),
          MainBottomNavigation(selectedIndex: 1),
        ],
      ),
    ),
  );

  Widget _summaryCard(
    IconData icon,
    String label,
    double? value,
    String caption,
  ) => Container(
    padding: EdgeInsets.all(11),
    decoration: BoxDecoration(
      color: label == 'Semester GPA'
          ? _colors.primaryContainer
          : _colors.surface,
      borderRadius: BorderRadius.circular(15),
      border: Border.all(
        color: label == 'Semester GPA'
            ? Color(0xFFDCE4FF)
            : _colors.outlineVariant,
      ),
      boxShadow: [
        BoxShadow(
          color: Color(0x080F172A),
          blurRadius: 9,
          offset: Offset(0, 3),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: _colors.primary, size: 16),
            SizedBox(width: 5),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: _colors.primary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: 5),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              value?.toStringAsFixed(2) ?? '—',
              style: TextStyle(
                fontSize: 27,
                height: 1,
                fontWeight: FontWeight.w700,
              ),
            ),
            Padding(
              padding: EdgeInsets.only(left: 4, bottom: 2),
              child: Text(
                '/ 4.00',
                style: TextStyle(color: _colors.onSurfaceVariant, fontSize: 11),
              ),
            ),
          ],
        ),
        SizedBox(height: 5),
        Text(
          caption,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: _colors.onSurfaceVariant, fontSize: 11),
        ),
      ],
    ),
  );

  Widget _courseList() {
    if (_entries.isEmpty) {
      return Container(
        padding: EdgeInsets.all(20),
        decoration: _card,
        child: Text(
          'No courses in this semester yet. Add a course to get started.',
          textAlign: TextAlign.center,
          style: TextStyle(color: _colors.onSurfaceVariant),
        ),
      );
    }
    return Container(
      padding: EdgeInsets.fromLTRB(10, 8, 10, 5),
      decoration: _card,
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: Text('Course', style: _tableHeader)),
              SizedBox(
                width: 66,
                child: Text(
                  'Grade',
                  textAlign: TextAlign.center,
                  style: _tableHeader,
                ),
              ),
              SizedBox(
                width: 58,
                child: Text(
                  'Credit hrs',
                  textAlign: TextAlign.center,
                  style: _tableHeader,
                ),
              ),
            ],
          ),
          Divider(height: 14),
          ..._entries.map(
            (entry) => Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            entry.course.courseName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            entry.course.courseCode,
                            style: TextStyle(
                              color: _colors.onSurfaceVariant,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(
                      width: 62,
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: entry.gradePoints == null ? null : entry.grade,
                          hint: Text('—', style: TextStyle(fontSize: 12)),
                          isExpanded: true,
                          items: gpaGradePoints.keys
                              .map(
                                (grade) => DropdownMenuItem(
                                  value: grade,
                                  child: Text(
                                    grade,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (value) =>
                              _setGrade(entry.course.courseId, value),
                        ),
                      ),
                    ),
                    SizedBox(width: 6),
                    SizedBox(
                      width: 54,
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<int>(
                          value: entry.creditHours.clamp(1, 6),
                          isExpanded: true,
                          items: List.generate(6, (index) => index + 1)
                              .map(
                                (hours) => DropdownMenuItem(
                                  value: hours,
                                  child: Text(
                                    '$hours',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (value) =>
                              _setCredits(entry.course.courseId, value),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Remove from GPA calculator',
                      onPressed: () => _removeCourse(entry.course),
                      icon: Icon(
                        Icons.close,
                        size: 16,
                        color: _colors.onSurfaceVariant,
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
                Divider(height: 1),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _previousCard() => Container(
    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 11),
    decoration: BoxDecoration(
      color: _colors.surfaceContainer,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: _colors.surface,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(Icons.layers_outlined, color: _colors.primary, size: 19),
        ),
        SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Previous academic record',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              Text(
                _previousCgpa == null
                    ? 'Not set · first-semester estimate'
                    : '${_previousCgpa!.toStringAsFixed(2)} CGPA over $_previousCredits credits',
                style: TextStyle(color: _colors.onSurfaceVariant, fontSize: 11),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: _editPreviousRecord,
          icon: Icon(Icons.edit_outlined, color: _colors.primary, size: 18),
          tooltip: 'Edit previous record',
        ),
      ],
    ),
  );

  void _message(String value) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(value)));
  BoxDecoration get _card => BoxDecoration(
    color: _colors.surface,
    borderRadius: BorderRadius.all(Radius.circular(15)),
    border: Border.fromBorderSide(BorderSide(color: _colors.outlineVariant)),
    boxShadow: [
      BoxShadow(color: Color(0x080F172A), blurRadius: 9, offset: Offset(0, 3)),
    ],
  );
  TextStyle get _eyebrow => TextStyle(
    color: _colors.primary,
    fontSize: 11,
    fontWeight: FontWeight.w700,
    letterSpacing: 1.2,
  );
  TextStyle get _title => TextStyle(
    color: _colors.onSurface,
    fontSize: 28,
    fontWeight: FontWeight.w700,
    height: 1.15,
  );
  TextStyle get _subtitle =>
      TextStyle(color: _colors.onSurfaceVariant, fontSize: 14);
  TextStyle get _section => TextStyle(
    color: _colors.onSurface,
    fontSize: 19,
    fontWeight: FontWeight.w700,
  );
  TextStyle get _tableHeader => TextStyle(
    color: _colors.onSurfaceVariant,
    fontSize: 11,
    fontWeight: FontWeight.w600,
  );
}
