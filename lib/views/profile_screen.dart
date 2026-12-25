import '../l10n/tr.dart';
import '../widgets/app_notice.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../controllers/auth_controller.dart';
import '../controllers/planner_controller.dart';
import '../models/attendance_model.dart';
import '../models/student_model.dart';
import '../services/academic_record_service.dart';
import '../services/student_store.dart';
import '../routes/app_routes.dart';

import '../widgets/academic_header.dart';
import '../widgets/main_bottom_navigation.dart';
import '../widgets/name_text.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _auth = AuthController();
  final _planner = PlannerController();
  StudentModel? _student;
  List<AttendanceModel> _attendance = [];
  bool _loading = true;
  bool _uploading = false;
  String? _error;
  double? _academicGpa;
  double? _academicCgpa;

  ColorScheme get _colors => Theme.of(context).colorScheme;
  @override
  void initState() {
    super.initState();
    StudentStore.changed.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    StudentStore.changed.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = _student == null;
      _error = null;
    });
    try {
      final (student, attendance, academic) = await (
        _auth.loadCurrentStudentProfile(withPhoto: true),
        _planner.getAttendanceRecords().catchError((_) => <AttendanceModel>[]),
        AcademicRecordService().load().catchError((_) => <String, dynamic>{}),
      ).wait;
      _student = student;
      _attendance = attendance;
      _academicGpa = (academic['semesterGpa'] as num?)?.toDouble();
      _academicCgpa = (academic['estimatedCgpa'] as num?)?.toDouble();
      if (_student == null) {
        _error = tr('Your student profile could not be found.');
      }
    } catch (_) {
      _error = tr(
        'Your profile could not be loaded. Check your connection and try again.',
      );
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _pickPhoto() async {
    if (_uploading) return;
    XFile? image;
    try {
      // The photo is shown small, so a full camera picture is not needed.
      image = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
    } catch (_) {
      if (mounted) _message('Cannot access photos.');
      return;
    }
    if (image == null || !mounted) return;
    setState(() => _uploading = true);
    final error = await _auth.uploadProfilePhoto(image);
    if (mounted) setState(() => _uploading = false);
    if (!mounted) return;
    if (error != null) {
      _message(error);
      return;
    }
    _message('Profile photo updated.', success: true);
  }

  double? get _attendancePercent {
    final held = _attendance.fold<int>(
      0,
      (sum, item) => sum + item.classesHeld,
    );
    final attended = _attendance.fold<int>(
      0,
      (sum, item) => sum + item.classesAttended,
    );
    return held == 0 ? null : attended / held * 100;
  }

  @override
  Widget build(BuildContext context) {
    final student = _student;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            AcademicHeader(semester: student?.currentSemester ?? ''),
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
                          Text(tr(_error!), textAlign: TextAlign.center),
                          TextButton(
                            onPressed: _load,
                            child: Text(tr('Try again')),
                          ),
                        ],
                      ),
                    )
                  : RefreshIndicator(
                      color: _colors.primary,
                      onRefresh: _load,
                      child: ListView(
                        padding: EdgeInsets.fromLTRB(20, 14, 20, 20),
                        children: [
                          Text(tr('STUDENT ACCOUNT'), style: _eyebrow),
                          SizedBox(height: 4),
                          Text(tr('Profile'), style: _title),
                          SizedBox(height: 2),
                          Text(
                            tr('Your academic record and personal details.'),
                            style: _subtitle,
                          ),
                          SizedBox(height: 16),
                          _profileCard(student!),
                          SizedBox(height: 16),
                          Text(tr('Academic overview'), style: _section),
                          SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: _metric(
                                  Icons.trending_up,
                                  tr('GPA'),
                                  _grade(_academicGpa),
                                ),
                              ),
                              SizedBox(width: 8),
                              Expanded(
                                child: _metric(
                                  Icons.school_outlined,
                                  tr('CGPA'),
                                  _grade(_academicCgpa),
                                ),
                              ),
                              SizedBox(width: 8),
                              Expanded(
                                child: _metric(
                                  Icons.check,
                                  tr('Attendance'),
                                  _attendancePercent == null
                                      ? '—'
                                      : '${_attendancePercent!.round()}%',
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 16),
                          Text(tr('Academic details'), style: _section),
                          SizedBox(height: 8),
                          _details(student),
                          SizedBox(height: 14),
                          Material(
                            color: _colors.surfaceContainer,
                            borderRadius: BorderRadius.circular(13),
                            child: InkWell(
                              onTap: () => context.push(AppRoutes.settings),
                              borderRadius: BorderRadius.circular(13),
                              child: Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 11,
                                ),
                                child: Row(
                                  children: [
                                    Icon(Icons.tune, color: _colors.primary),
                                    SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        tr('Settings'),
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    Icon(
                                      Icons.chevron_right,
                                      color: _colors.onSurfaceVariant,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          SizedBox(height: 12),
                          TextButton.icon(
                            onPressed: () =>
                                context.push(AppRoutes.gpaCalculator),
                            icon: Icon(Icons.calculate_outlined),
                            label: Text(tr('GPA / CGPA Calculator')),
                          ),
                        ],
                      ),
                    ),
            ),
            MainBottomNavigation(selectedIndex: 4),
          ],
        ),
      ),
    );
  }

  Widget _profileCard(StudentModel student) => Container(
    padding: EdgeInsets.all(13),
    decoration: _card,
    child: Row(
      children: [
        Tooltip(
          message: tr('Change profile photo'),
          child: GestureDetector(
            onTap: _pickPhoto,
            child: Stack(
              children: [
                CircleAvatar(
                  radius: 32,
                  backgroundColor: _colors.primaryContainer,
                  backgroundImage: student.profilePhotoUrl.isNotEmpty
                      ? ResizeImage(
                          NetworkImage(student.profilePhotoUrl),
                          width: 256,
                          policy: ResizeImagePolicy.fit,
                        )
                      : null,
                  child: student.profilePhotoUrl.isEmpty
                      ? Icon(
                          Icons.person_outline,
                          size: 31,
                          color: _colors.primary,
                        )
                      : null,
                ),
                PositionedDirectional(
                  end: 0,
                  bottom: 0,
                  child: Container(
                    padding: EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: _colors.primary,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.camera_alt_outlined,
                      size: 12,
                      color: _colors.surface,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              NameText(
                student.fullName.isEmpty ? tr('Student') : student.fullName,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              NameText(
                student.degreeProgram.isEmpty
                    ? tr('Student')
                    : student.degreeProgram,
                style: TextStyle(color: _colors.onSurfaceVariant, fontSize: 12),
              ),
            ],
          ),
        ),
        TextButton.icon(
          onPressed: () => context.push('${AppRoutes.profileSetup}?edit=true'),
          icon: Icon(Icons.edit_outlined, size: 15),
          label: Text(tr('Edit')),
          style: TextButton.styleFrom(
            backgroundColor: _colors.primaryContainer,
            foregroundColor: _colors.primary,
          ),
        ),
      ],
    ),
  );

  Widget _metric(IconData icon, String title, String value) => Container(
    padding: EdgeInsets.all(10),
    decoration: _card,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: _colors.primaryContainer,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(icon, color: _colors.primary, size: 17),
        ),
        SizedBox(height: 6),
        Text(
          value,
          style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700),
        ),
        Text(
          title,
          style: TextStyle(color: _colors.onSurfaceVariant, fontSize: 11),
        ),
      ],
    ),
  );

  Widget _details(StudentModel student) => Container(
    padding: EdgeInsets.symmetric(horizontal: 12),
    decoration: _card,
    child: Column(
      children: [
        _detail(Icons.mail_outline, tr('Email'), student.email),
        Divider(height: 1),
        _detail(
          Icons.account_balance_outlined,
          tr('University'),
          student.university,
        ),
        Divider(height: 1),
        _detail(
          Icons.menu_book_outlined,
          tr('Department'),
          trOption(student.department),
        ),
        Divider(height: 1),
        _detail(
          Icons.calendar_month_outlined,
          tr('Semester'),
          trOption(student.currentSemester),
        ),
        if (student.studentId.isNotEmpty) ...[
          Divider(height: 1),
          _detail(Icons.badge_outlined, tr('Student ID'), student.studentId),
        ],
      ],
    ),
  );

  Widget _detail(IconData icon, String title, String value) => Padding(
    padding: EdgeInsets.symmetric(vertical: 9),
    child: Row(
      children: [
        Icon(icon, color: _colors.primary, size: 19),
        SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(color: _colors.onSurfaceVariant, fontSize: 11),
              ),
              Text(
                value.isEmpty ? tr('Not provided') : value,
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  String _grade(double? value) =>
      value == null ? '—' : value.toStringAsFixed(2);
  void _message(String value, {bool success = false}) =>
      showNotice(context, value, success: success);
  BoxDecoration get _card => BoxDecoration(
    color: _colors.surface,
    borderRadius: BorderRadius.all(Radius.circular(15)),
    border: Border.fromBorderSide(BorderSide(color: _colors.outlineVariant)),
    boxShadow: [
      BoxShadow(color: Color(0x080F172A), blurRadius: 10, offset: Offset(0, 3)),
    ],
  );
  TextStyle get _eyebrow => TextStyle(
    color: _colors.primary,
    fontSize: 11,
    fontWeight: FontWeight.w700,
    letterSpacing: trSpacing(1.2),
  );
  TextStyle get _title => TextStyle(
    color: _colors.onSurface,
    fontSize: 29,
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
}
