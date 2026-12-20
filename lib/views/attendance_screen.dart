import 'package:flutter/material.dart';

import '../controllers/courses_controller.dart';
import '../controllers/planner_controller.dart';
import '../models/attendance_model.dart';
import '../models/course_model.dart';
import '../theme/app_colors.dart';
import '../widgets/main_bottom_navigation.dart';

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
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
      _validationError = 'Could not load attendance for this course.';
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
    final below = _valid && current < _required;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _brandHeader(),
            Expanded(
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                      children: [
                        const Text(
                          'ACADEMIC TOOLS',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: .8,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Attendance Calculator',
                          style: TextStyle(
                            color: AppColors.primaryText,
                            fontSize: 27,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'See how many classes you need to attend.',
                          style: TextStyle(
                            color: AppColors.secondaryText,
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
                                  : const Text('Save attendance'),
                            ),
                          ),
                          if (_validationError != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                _validationError!,
                                style: const TextStyle(
                                  color: AppColors.error,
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

  Widget _recordsCard(CourseModel course) => Container(
    padding: const EdgeInsets.all(13),
    decoration: _cardDecoration(),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Class records',
          style: TextStyle(
            color: AppColors.primaryText,
            fontSize: 19,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 7),
        DropdownButtonFormField<String>(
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
                  child: Text(
                    '${item.courseName} · ${item.courseCode}',
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                    overflow: TextOverflow.ellipsis,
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
              child: _numberInput(_heldController, 'Classes held', 'classes'),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _numberInput(
                _attendedController,
                'Classes attended',
                'classes',
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _numberInput(_requiredController, 'Required attendance', '%'),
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
        style: const TextStyle(
          color: AppColors.primaryText,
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
          fillColor: const Color(0xFFF8FAFC),
          suffixText: suffix,
          suffixStyle: const TextStyle(
            color: AppColors.secondaryText,
            fontSize: 10,
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 10,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFDCE4F0)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFDCE4F0)),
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
            const Expanded(
              child: Text(
                'Current attendance',
                style: TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const Text(
              'Required',
              style: TextStyle(color: AppColors.secondaryText, fontSize: 10),
            ),
            const SizedBox(width: 8),
            Text(
              '$_required%',
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          _held == 0 ? '—' : '${current.toStringAsFixed(1)}%',
          style: const TextStyle(
            color: AppColors.primaryText,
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
              child: _metric(calculations.allowedAbsences, 'Allowed absences'),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _metric(
                calculations.classesToRecover,
                'Classes to recover',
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
                    color: const Color(0xFFE8EEF5),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    width: actual,
                    decoration: BoxDecoration(
                      color: below
                          ? const Color(0xFFF59E0B)
                          : AppColors.success,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                Positioned(
                  left: (req - 1.5).clamp(0.0, width - 3),
                  top: 0,
                  bottom: 0,
                  child: Container(width: 3, color: AppColors.primary),
                ),
              ],
            ),
          );
        },
      );

  Widget _metric(int value, String label) => Container(
    padding: const EdgeInsets.all(9),
    decoration: BoxDecoration(
      color: const Color(0xFFF1F5F9),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value < 0 ? '—' : '$value',
          style: const TextStyle(
            color: AppColors.primaryText,
            fontSize: 21,
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(
          label,
          style: const TextStyle(color: AppColors.secondaryText, fontSize: 10),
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
      color: below ? const Color(0xFFFFFBEB) : const Color(0xFFF0FDF4),
      border: Border.all(
        color: below ? const Color(0xFFFCD34D) : const Color(0xFFBBF7D0),
      ),
      borderRadius: BorderRadius.circular(15),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          below ? Icons.warning_amber_outlined : Icons.check_circle_outline,
          color: below ? const Color(0xFFB45309) : AppColors.success,
          size: 18,
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                below
                    ? 'Below the $_required% requirement'
                    : 'Attendance requirement met',
                style: TextStyle(
                  color: below
                      ? const Color(0xFF92400E)
                      : const Color(0xFF166534),
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                _held == 0
                    ? 'Enter your class records to calculate attendance.'
                    : below
                    ? calculations.classesToRecover < 0
                          ? 'Past absences make 100% attendance impossible.'
                          : 'Attend your next ${calculations.classesToRecover} classes in a row to reach $_required%.'
                    : 'You can miss ${calculations.allowedAbsences} more classes while meeting your requirement.',
                style: TextStyle(
                  color: below
                      ? const Color(0xFF92400E)
                      : const Color(0xFF166534),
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
    child: const Text(
      'Add a course before recording attendance.',
      textAlign: TextAlign.center,
      style: TextStyle(color: AppColors.secondaryText, fontSize: 13),
    ),
  );

  Future<void> _save() async {
    final course = _selected;
    if (course == null) return;
    if (_held < 0 ||
        _attended < 0 ||
        _attended > _held ||
        _required < 1 ||
        _required > 100) {
      setState(
        () => _validationError = 'Enter valid values: attended cannot exceed held and required attendance must be 1–100%.',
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
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Attendance saved.')));
    }
  }

  BoxDecoration _cardDecoration() => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(16),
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
