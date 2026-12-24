import '../l10n/tr.dart';
import '../widgets/semester_label.dart';
import '../widgets/app_notice.dart';
import '../widgets/unimate_logo.dart';

import 'package:flutter/material.dart';

import '../controllers/courses_controller.dart';
import '../controllers/planner_controller.dart';
import '../models/attendance_model.dart';
import '../models/course_model.dart';
import '../theme/app_colors.dart';
import '../theme/app_palette.dart';
import '../widgets/main_bottom_navigation.dart';
import '../widgets/name_text.dart';

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  AppPalette get _colors => AppPalette.of(context);
  final _coursesController = CoursesController();
  final _controller = PlannerController();
  final _heldController = TextEditingController();
  final _attendedController = TextEditingController();
  final _requiredController = TextEditingController(text: '75');
  List<CourseModel> _courses = [];
  CourseModel? _selected;
  bool _loading = true;
  bool _saving = false;
  String? _validationError;

  int get _held => int.tryParse(_heldController.text) ?? 0;
  int get _attended => int.tryParse(_attendedController.text) ?? 0;
  int get _required => int.tryParse(_requiredController.text) ?? 75;
  bool get _valid =>
      _held >= 0 &&
      _attended >= 0 &&
      _attended <= _held &&
      _required >= 1 &&
      _required <= 100;
  AttendanceCalculations get _calculations => AttendanceCalculations.calculate(
    held: _held,
    attended: _attended,
    requiredPercent: _required,
  );

  @override
  void initState() {
    super.initState();
    for (final controller in [
      _heldController,
      _attendedController,
      _requiredController,
    ]) {
      controller.addListener(() => setState(() => _validationError = null));
    }
    _load();
  }

  Future<void> _load() async {
    if (!_loading) setState(() => _loading = true);
    await _coursesController.load();
    _courses = _coursesController.courses;
    if (_courses.isNotEmpty) {
      _selected = _courses.first;
      await _loadRecord(_selected!);
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _loadRecord(CourseModel course) async {
    setState(() => _loading = true);
    try {
      final record = await _controller.getAttendance(course.courseId);
      if (record == null) {
        _heldController.text = '0';
        _attendedController.text = '0';
        _requiredController.text = '75';
      } else {
        _heldController.text = record.classesHeld.toString();
        _attendedController.text = record.classesAttended.toString();
        _requiredController.text = record.requiredPercentage.toString();
      }
      _validationError = null;
    } catch (_) {
      _validationError = tr('Could not load attendance for this course.');
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  void dispose() {
    _heldController.dispose();
    _attendedController.dispose();
    _requiredController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final course = _selected;
    final calculations = _calculations;
    final current = _valid ? calculations.current : 0.0;
    final below = !_valid || _held == 0 || current < _required;
    return Scaffold(
      backgroundColor: _colors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _brandHeader(),
            Expanded(
              child: _loading
                  ? Center(
                      child: CircularProgressIndicator(color: _colors.primary),
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 88),
                      children: [
                        Text(
                          tr('ACADEMIC TOOLS'),
                          style: TextStyle(
                            color: _colors.primary,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: trSpacing(.8),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          tr('Attendance Calculator'),
                          style: TextStyle(
                            color: _colors.text,
                            fontSize: 27,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          tr('See how many classes you need to attend.'),
                          style: TextStyle(
                            color: _colors.secondaryText,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 15),
                        if (course == null)
                          _emptyCourses()
                        else ...[
                          _recordsCard(course),
                          const SizedBox(height: 14),
                          _currentCard(calculations, current, below),
                          const SizedBox(height: 14),
                          _warningCard(calculations, current, below),
                          const SizedBox(height: 15),
                          SizedBox(
                            height: 47,
                            child: ElevatedButton(
                              onPressed: _saving ? null : _save,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: _saving
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Text(tr('Save attendance')),
                            ),
                          ),
                          if (_validationError != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                _validationError!,
                                style: TextStyle(
                                  color: _colors.error,
                                  fontSize: 12,
                                ),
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

  Widget _recordsCard(CourseModel course) => Container(
    padding: const EdgeInsets.all(13),
    decoration: _cardDecoration(),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tr('Class records'),
          style: TextStyle(
            color: _colors.text,
            fontSize: 19,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 7),
        DropdownButtonFormField<String>(
          isExpanded: true,
          initialValue: course.courseId,
          decoration: const InputDecoration(
            isDense: true,
            border: InputBorder.none,
            contentPadding: EdgeInsets.zero,
          ),
          items: _courses
              .map(
                (item) => DropdownMenuItem(
                  value: item.courseId,
                  child: NameText(
                    '${item.courseName} · ${item.courseCode}',
                    style: TextStyle(
                      color: _colors.primary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              )
              .toList(),
          onChanged: (id) {
            final value = _courses.firstWhere((item) => item.courseId == id);
            setState(() => _selected = value);
            _loadRecord(value);
          },
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _numberInput(
                _heldController,
                tr('Classes held'),
                tr('classes'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _numberInput(
                _attendedController,
                tr('Classes attended'),
                tr('classes'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _numberInput(_requiredController, tr('Required attendance'), '%'),
      ],
    ),
  );

  Widget _numberInput(
    TextEditingController controller,
    String label,
    String suffix,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: TextStyle(
          color: _colors.text,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
      const SizedBox(height: 5),
      TextField(
        controller: controller,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(
          isDense: true,
          filled: true,
          fillColor: _colors.background,
          suffixText: suffix,
          suffixStyle: TextStyle(color: _colors.secondaryText, fontSize: 10),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 10,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: _colors.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: _colors.border),
          ),
        ),
      ),
    ],
  );

  Widget _currentCard(
    AttendanceCalculations calculations,
    double current,
    bool below,
  ) => Container(
    padding: const EdgeInsets.all(13),
    decoration: _cardDecoration(),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                tr('Current attendance'),
                style: TextStyle(
                  color: _colors.secondaryText,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Text(
              tr('Required'),
              style: TextStyle(color: _colors.secondaryText, fontSize: 10),
            ),
            const SizedBox(width: 8),
            Text(
              '$_required%',
              style: TextStyle(
                color: _colors.primary,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          _held == 0 ? '—' : '${current.toStringAsFixed(1)}%',
          style: TextStyle(
            color: _colors.text,
            fontSize: 29,
            height: 1.1,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 11),
        _attendanceBar(current, _required, below),
        const SizedBox(height: 11),
        Row(
          children: [
            Expanded(
              child: _metric(
                calculations.allowedAbsences,
                tr('Allowed absences'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _metric(
                calculations.classesToRecover,
                tr('Classes to recover'),
              ),
            ),
          ],
        ),
      ],
    ),
  );

  Widget _attendanceBar(double current, int required, bool below) =>
      LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final req = width * required / 100;
          final actual = width * (current / 100).clamp(0.0, 1.0);
          return SizedBox(
            height: 8,
            child: Stack(
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: _colors.track,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Container(
                    width: actual,
                    decoration: BoxDecoration(
                      color: below ? const Color(0xFFF59E0B) : _colors.success,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                PositionedDirectional(
                  start: (req - 1.5).clamp(0.0, width - 3),
                  top: 0,
                  bottom: 0,
                  child: Container(width: 3, color: _colors.primary),
                ),
              ],
            ),
          );
        },
      );

  Widget _metric(int value, String label) => Container(
    padding: const EdgeInsets.all(9),
    decoration: BoxDecoration(
      color: _colors.muted,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value < 0 ? '—' : '$value',
          style: TextStyle(
            color: _colors.text,
            fontSize: 21,
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(
          label,
          style: TextStyle(color: _colors.secondaryText, fontSize: 10),
        ),
      ],
    ),
  );

  Widget _warningCard(
    AttendanceCalculations calculations,
    double current,
    bool below,
  ) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: below
          ? _colors.pick(0xFFFFFBEB, 0xFF33260F)
          : _colors.pick(0xFFF0FDF4, 0xFF12301F),
      border: Border.all(
        color: below
            ? _colors.pick(0xFFFCD34D, 0xFF8A5A14)
            : _colors.pick(0xFFBBF7D0, 0xFF1F6B3F),
      ),
      borderRadius: BorderRadius.circular(15),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          below ? Icons.warning_amber_outlined : Icons.check_circle_outline,
          color: below ? _colors.pick(0xFFB45309, 0xFFFBBF24) : _colors.success,
          size: 18,
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                !_valid || _held == 0
                    ? tr('Enter valid class records')
                    : below
                    ? tr('Below the {n}% requirement', {'n': _required})
                    : tr('Attendance requirement met'),
                style: TextStyle(
                  color: below
                      ? _colors.pick(0xFF92400E, 0xFFFCD34D)
                      : _colors.pick(0xFF166534, 0xFF86EFAC),
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                _held == 0
                    ? tr('Enter your class records to calculate attendance.')
                    : below
                    ? calculations.classesToRecover < 0
                          ? tr('Past absences make 100% attendance impossible.')
                          : tr(
                              'Attend your next {n} classes in a row to reach {percent}%.',
                              {
                                'n': calculations.classesToRecover,
                                'percent': _required,
                              },
                            )
                    : tr(
                        'You can miss {n} more classes while meeting your requirement.',
                        {'n': calculations.allowedAbsences},
                      ),
                style: TextStyle(
                  color: below
                      ? _colors.pick(0xFF92400E, 0xFFFCD34D)
                      : _colors.pick(0xFF166534, 0xFF86EFAC),
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _emptyCourses() => Container(
    padding: const EdgeInsets.all(20),
    decoration: _cardDecoration(),
    child: Column(
      children: [
        Text(
          tr(
            _coursesController.errorMessage ??
                'Add a course before recording attendance.',
          ),
          textAlign: TextAlign.center,
          style: TextStyle(color: _colors.secondaryText, fontSize: 13),
        ),
        if (_coursesController.errorMessage != null)
          TextButton(onPressed: _load, child: Text(tr('Try again'))),
      ],
    ),
  );

  Future<void> _save() async {
    final course = _selected;
    if (course == null) return;
    if (_held <= 0 ||
        _attended < 0 ||
        _attended > _held ||
        _required < 1 ||
        _required > 100) {
      setState(
        () => _validationError = tr(
          'Enter at least one class. Attended cannot exceed held. Required attendance must be 1–100%.',
        ),
      );
      return;
    }
    setState(() {
      _saving = true;
      _validationError = null;
    });
    final error = await _controller.saveAttendance(
      AttendanceModel(
        courseId: course.courseId,
        courseName: course.courseName,
        courseCode: course.courseCode,
        classesHeld: _held,
        classesAttended: _attended,
        requiredPercentage: _required,
      ),
    );
    if (!mounted) return;
    setState(() {
      _saving = false;
      _validationError = error;
    });
    if (error == null) {
      showNotice(context, 'Attendance saved.', success: true);
    } else {
      showNotice(context, error);
    }
  }

  BoxDecoration _cardDecoration() => BoxDecoration(
    color: _colors.surface,
    borderRadius: BorderRadius.circular(16),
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
