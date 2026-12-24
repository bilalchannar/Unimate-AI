import '../l10n/tr.dart';
import '../widgets/app_notice.dart';
import '../widgets/unimate_logo.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../controllers/auth_controller.dart';
import '../models/student_model.dart';
import '../routes/app_routes.dart';
import '../theme/app_colors.dart';
import '../theme/app_palette.dart';

class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({this.isEditing = false, super.key});

  final bool isEditing;

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  AppPalette get _colors => AppPalette.of(context);
  static const _universities = [
    'COMSATS University Islamabad',
    'National University of Sciences and Technology',
    'FAST-NUCES',
    'Air University',
    'Other',
  ];

  static const _departments = [
    'Computer Science',
    'Software Engineering',
    'Information Technology',
    'Electrical Engineering',
    'Business Administration',
    'Other',
  ];

  final _formKey = GlobalKey<FormState>();
  final _authController = AuthController();
  final _otherUniversityController = TextEditingController();
  final _fullNameController = TextEditingController();
  final _otherDepartmentController = TextEditingController();
  final _studentIdController = TextEditingController();

  String? _university;
  String? _department;
  String _degree = 'BS';
  String? _semester;
  bool _loadingProfile = true;
  bool _saving = false;
  String? _loadError;

  List<String> get _semesterOptions {
    final semesterCount = switch (_degree) {
      'MS' => 4,
      'PhD' => 6,
      _ => 8,
    };
    return List.generate(semesterCount, (index) {
      final number = index + 1;
      final suffix = switch (number % 10) {
        1 when number != 11 => 'st',
        2 when number != 12 => 'nd',
        3 when number != 13 => 'rd',
        _ => 'th',
      };
      return '$number$suffix Semester';
    });
  }

  List<String> get _universityOptions =>
      _withExistingOption(_universities, _university);

  List<String> get _departmentOptions =>
      _withExistingOption(_departments, _department);

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _otherUniversityController.dispose();
    _fullNameController.dispose();
    _otherDepartmentController.dispose();
    _studentIdController.dispose();
    super.dispose();
  }

  List<String> _withExistingOption(List<String> options, String? value) {
    if (value != null && value.isNotEmpty && !options.contains(value)) {
      return [value, ...options];
    }
    return options;
  }

  Future<void> _loadProfile() async {
    final user = _authController.currentUser;
    if (user == null) {
      if (mounted) context.go(AppRoutes.login);
      return;
    }

    final student = await _authController.loadCurrentStudentProfile();
    if (!mounted) return;
    if (student?.profileCompleted == true && !widget.isEditing) {
      context.go(AppRoutes.dashboard);
      return;
    }

    setState(() {
      _loadError = _authController.profileError;
      if (student != null) {
        _fullNameController.text = student.fullName;
        _university = student.university.isEmpty ? null : student.university;
        final department = student.department.isNotEmpty
            ? student.department
            : _departmentFromDegreeProgram(student.degreeProgram);
        _department = department.isEmpty ? null : department;
        _degree = _degreeFromProgram(student.degreeProgram);
        _semester = _semesterOptions.contains(student.currentSemester)
            ? student.currentSemester
            : null;
        _studentIdController.text = student.studentId;
      }
      _loadingProfile = false;
    });
  }

  String _degreeFromProgram(String program) {
    final normalized = program.trim().toUpperCase();
    if (normalized.startsWith('PHD') || normalized.startsWith('PH.D')) {
      return 'PhD';
    }
    if (normalized.startsWith('MS')) return 'MS';
    return 'BS';
  }

  String _departmentFromDegreeProgram(String program) {
    final trimmed = program.trim();
    for (final prefix in ['BS ', 'MS ']) {
      if (trimmed.toUpperCase().startsWith(prefix)) {
        return trimmed.substring(prefix.length).trim();
      }
    }
    return '';
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    final university = _university == 'Other'
        ? _otherUniversityController.text.trim()
        : _university!.trim();
    final department = _department == 'Other'
        ? _otherDepartmentController.text.trim()
        : _department!.trim();
    final user = _authController.currentUser!;
    final current =
        _authController.studentProfile ??
        StudentModel(
          uid: user.id,
          fullName: (user.userMetadata?['full_name'] as String?) ?? '',
          email: user.email ?? '',
        );
    final error = await _authController.updateStudentProfile(
      current.copyWith(
        fullName: _fullNameController.text.trim(),
        university: university,
        department: department,
        degreeProgram: _degree,
        currentSemester: _semester!,
        studentId: _studentIdController.text.trim(),
        profileCompleted: true,
      ),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (error != null) {
      _showMessage(error);
      return;
    }
    _showMessage(
      widget.isEditing ? tr('Profile updated.') : tr('Profile saved.'),
      success: true,
    );
    context.go(widget.isEditing ? AppRoutes.profile : AppRoutes.dashboard);
  }

  Future<void> _goBack() async {
    if (widget.isEditing) {
      context.go(AppRoutes.profile);
      return;
    }
    await _authController.signOut();
    if (mounted) context.go(AppRoutes.login);
  }

  Future<void> _signOut() async {
    await _authController.signOut();
    if (mounted) context.go(AppRoutes.login);
  }

  void _showMessage(String message, {bool success = false}) =>
      showNotice(context, message, success: success);

  String? _required(String? value) {
    if (value == null || value.trim().isEmpty) {
      return tr('This field is required.');
    }
    return null;
  }

  String? _requiredSelection(String? value) {
    if (value == null || value.isEmpty) {
      return tr('Please select an option.');
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    if (_loadingProfile) {
      return Scaffold(
        backgroundColor: _colors.background,
        body: Center(child: CircularProgressIndicator(color: _colors.primary)),
      );
    }

    if (_loadError != null) {
      return Scaffold(
        backgroundColor: _colors.background,
        body: BrandedArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.cloud_off_outlined,
                    color: _colors.secondaryText,
                    size: 36,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    tr('Your profile could not be loaded.'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _colors.text,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextButton(
                    onPressed: () => setState(() {
                      _loadingProfile = true;
                      _loadError = null;
                      _loadProfile();
                    }),
                    child: Text(tr('Try again')),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: _colors.background,
      body: BrandedArea(
        child: Form(
          autovalidateMode: AutovalidateMode.onUserInteraction,
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: tr('Back'),
                      onPressed: _goBack,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints.tightFor(
                        width: 28,
                        height: 32,
                      ),
                      icon: Icon(
                        Icons.arrow_back_ios_new,
                        color: _colors.text,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      tr('PROFILE SETUP'),
                      style: textTheme.labelSmall?.copyWith(
                        color: _colors.primary,
                        fontWeight: FontWeight.w800,
                        letterSpacing: trSpacing(0.2),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      tr('STEP 1 OF 1'),
                      style: textTheme.labelSmall?.copyWith(
                        color: _colors.secondaryText,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: 1,
                    minHeight: 4,
                    backgroundColor: _colors.track,
                    color: _colors.primary,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  widget.isEditing
                      ? tr('Edit your profile')
                      : tr('Make it yours'),
                  style: textTheme.headlineMedium?.copyWith(
                    color: _colors.text,
                    fontSize: 29,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  tr('Tell us a little about your academic journey.'),
                  style: textTheme.bodyMedium?.copyWith(
                    color: _colors.secondaryText,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 24),
                _fieldLabel(tr('Full name')),
                const SizedBox(height: 7),
                _textInput(
                  controller: _fullNameController,
                  hint: tr('Enter your full name'),
                  validator: _required,
                ),
                const SizedBox(height: 16),
                _fieldLabel(tr('University')),
                const SizedBox(height: 7),
                _dropdown<String>(
                  value: _university,
                  options: _universityOptions,
                  hint: tr('Select your university'),
                  validator: _requiredSelection,
                  onChanged: (value) => setState(() => _university = value),
                ),
                if (_university == 'Other') ...[
                  const SizedBox(height: 10),
                  _textInput(
                    controller: _otherUniversityController,
                    hint: tr('Enter your university'),
                    validator: _required,
                  ),
                ],
                const SizedBox(height: 16),
                _fieldLabel(tr('Department')),
                const SizedBox(height: 7),
                _dropdown<String>(
                  value: _department,
                  options: _departmentOptions,
                  hint: tr('Select your department'),
                  validator: _requiredSelection,
                  onChanged: (value) => setState(() => _department = value),
                ),
                if (_department == 'Other') ...[
                  const SizedBox(height: 10),
                  _textInput(
                    controller: _otherDepartmentController,
                    hint: tr('Enter your department'),
                    validator: _required,
                  ),
                ],
                const SizedBox(height: 16),
                _fieldLabel(tr('Degree')),
                const SizedBox(height: 7),
                Row(
                  children: ['BS', 'MS', 'PhD'].map((degree) {
                    final selected = _degree == degree;
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsetsDirectional.only(
                          end: degree == 'PhD' ? 0 : 6,
                          start: degree == 'BS' ? 0 : 6,
                        ),
                        child: SizedBox(
                          height: 44,
                          child: OutlinedButton(
                            onPressed: () => setState(() {
                              _degree = degree;
                              if (!_semesterOptions.contains(_semester)) {
                                _semester = null;
                              }
                            }),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: selected
                                  ? _colors.tint
                                  : _colors.surface,
                              foregroundColor: selected
                                  ? _colors.primary
                                  : _colors.secondaryText,
                              side: BorderSide(
                                color: selected
                                    ? _colors.primary
                                    : _colors.border,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: Text(
                              degree,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                _fieldLabel(tr('Semester')),
                const SizedBox(height: 7),
                _dropdown<String>(
                  key: ValueKey(_degree),
                  value: _semester,
                  options: _semesterOptions,
                  hint: tr('Select semester'),
                  validator: _requiredSelection,
                  onChanged: (value) => setState(() => _semester = value),
                ),
                const SizedBox(height: 16),
                _fieldLabel(tr('Student ID')),
                const SizedBox(height: 7),
                _textInput(
                  controller: _studentIdController,
                  hint: tr('Enter your student ID'),
                  validator: _required,
                  textCapitalization: TextCapitalization.characters,
                ),
                const SizedBox(height: 38),
                _gradientButton(),
                const SizedBox(height: 16),
                Center(
                  child: Text(
                    tr('You can update these details anytime in Profile.'),
                    textAlign: TextAlign.center,
                    style: textTheme.bodySmall?.copyWith(
                      color: _colors.secondaryText,
                      fontSize: 12,
                    ),
                  ),
                ),
                if (widget.isEditing) ...[
                  const SizedBox(height: 8),
                  Center(
                    child: TextButton.icon(
                      onPressed: _signOut,
                      icon: const Icon(Icons.logout, size: 16),
                      label: Text(tr('Sign out')),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _fieldLabel(String label) {
    return Text(
      label,
      style: TextStyle(
        color: _colors.text,
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  Widget _dropdown<T>({
    Key? key,
    required T? value,
    required List<T> options,
    required String hint,
    required String? Function(T?) validator,
    required ValueChanged<T?> onChanged,
  }) {
    return DropdownButtonFormField<T>(
      key: key,
      initialValue: value,
      isExpanded: true,
      icon: Icon(Icons.keyboard_arrow_down, color: _colors.secondaryText),
      validator: validator,
      decoration: _inputDecoration(hint),
      dropdownColor: _colors.surface,
      items: options
          .map(
            (option) => DropdownMenuItem<T>(
              value: option,
              child: Text(
                trOption(option.toString()),
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 14),
              ),
            ),
          )
          .toList(),
      onChanged: onChanged,
    );
  }

  Widget _textInput({
    required TextEditingController controller,
    required String hint,
    required String? Function(String?) validator,
    TextCapitalization textCapitalization = TextCapitalization.none,
  }) {
    return TextFormField(
      controller: controller,
      textCapitalization: textCapitalization,
      validator: validator,
      decoration: _inputDecoration(hint),
      style: TextStyle(fontSize: 14, color: _colors.text),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: _colors.hint, fontSize: 14),
      filled: true,
      fillColor: _colors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: _colors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: _colors.primary),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: _colors.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: _colors.error),
      ),
    );
  }

  Widget _gradientButton() {
    return SizedBox(
      width: double.infinity,
      height: 53,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: AppColors.signatureGradient,
          borderRadius: BorderRadius.circular(12),
        ),
        child: ElevatedButton(
          onPressed: _saving ? null : _saveProfile,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            disabledBackgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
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
              : Text(
                  widget.isEditing ? tr('Save changes') : tr('Continue'),
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
        ),
      ),
    );
  }
}
