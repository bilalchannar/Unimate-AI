import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../controllers/auth_controller.dart';
import '../models/student_model.dart';
import '../routes/app_routes.dart';
import '../theme/app_colors.dart';

class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({this.isEditing = false, super.key});

  final bool isEditing;

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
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
          uid: user.uid,
          fullName: user.displayName ?? '',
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
    if (widget.isEditing) _showMessage('Profile updated.');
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

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  String? _required(String? value) {
    if (value == null || value.trim().isEmpty) return 'This field is required.';
    return null;
  }

  String? _requiredSelection(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please select an option.';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    if (_loadingProfile) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }

    if (_loadError != null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.cloud_off_outlined,
                    color: AppColors.secondaryText,
                    size: 36,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Your profile could not be loaded.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.primaryText,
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
                    child: const Text('Try again'),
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
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    IconButton(
                      onPressed: _goBack,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints.tightFor(
                        width: 28,
                        height: 32,
                      ),
                      icon: const Icon(
                        Icons.arrow_back_ios_new,
                        color: AppColors.primaryText,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'PROFILE SETUP',
                      style: textTheme.labelSmall?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.2,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'STEP 1 OF 1',
                      style: textTheme.labelSmall?.copyWith(
                        color: AppColors.secondaryText,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: const LinearProgressIndicator(
                    value: 1,
                    minHeight: 4,
                    backgroundColor: Color(0xFFE6EAF2),
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  widget.isEditing ? 'Edit your profile' : 'Make it yours',
                  style: textTheme.headlineMedium?.copyWith(
                    color: AppColors.primaryText,
                    fontSize: 29,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Tell us a little about your academic journey.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.secondaryText,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 24),
                _fieldLabel('Full name'),
                const SizedBox(height: 7),
                _textInput(
                  controller: _fullNameController,
                  hint: 'Enter your full name',
                  validator: _required,
                ),
                const SizedBox(height: 16),
                _fieldLabel('University'),
                const SizedBox(height: 7),
                _dropdown<String>(
                  value: _university,
                  options: _universityOptions,
                  hint: 'Select your university',
                  validator: _requiredSelection,
                  onChanged: (value) => setState(() => _university = value),
                ),
                if (_university == 'Other') ...[
                  const SizedBox(height: 10),
                  _textInput(
                    controller: _otherUniversityController,
                    hint: 'Enter your university',
                    validator: _required,
                  ),
                ],
                const SizedBox(height: 16),
                _fieldLabel('Department'),
                const SizedBox(height: 7),
                _dropdown<String>(
                  value: _department,
                  options: _departmentOptions,
                  hint: 'Select your department',
                  validator: _requiredSelection,
                  onChanged: (value) => setState(() => _department = value),
                ),
                if (_department == 'Other') ...[
                  const SizedBox(height: 10),
                  _textInput(
                    controller: _otherDepartmentController,
                    hint: 'Enter your department',
                    validator: _required,
                  ),
                ],
                const SizedBox(height: 16),
                _fieldLabel('Degree'),
                const SizedBox(height: 7),
                Row(
                  children: ['BS', 'MS', 'PhD'].map((degree) {
                    final selected = _degree == degree;
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(
                          right: degree == 'PhD' ? 0 : 6,
                          left: degree == 'BS' ? 0 : 6,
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
                                  ? const Color(0xFFF0EFFF)
                                  : Colors.white,
                              foregroundColor: selected
                                  ? AppColors.primary
                                  : AppColors.secondaryText,
                              side: BorderSide(
                                color: selected
                                    ? AppColors.primary
                                    : const Color(0xFFDCE4F0),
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
                _fieldLabel('Semester'),
                const SizedBox(height: 7),
                _dropdown<String>(
                  key: ValueKey(_degree),
                  value: _semester,
                  options: _semesterOptions,
                  hint: 'Select semester',
                  validator: _requiredSelection,
                  onChanged: (value) => setState(() => _semester = value),
                ),
                const SizedBox(height: 16),
                _fieldLabel('Student ID'),
                const SizedBox(height: 7),
                _textInput(
                  controller: _studentIdController,
                  hint: 'Enter your student ID',
                  validator: _required,
                  textCapitalization: TextCapitalization.characters,
                ),
                const SizedBox(height: 38),
                _gradientButton(),
                const SizedBox(height: 16),
                Center(
                  child: Text(
                    'You can update these details anytime in Profile.',
                    textAlign: TextAlign.center,
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.secondaryText,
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
                      label: const Text('Sign out'),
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
      style: const TextStyle(
        color: AppColors.primaryText,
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
      icon: const Icon(
        Icons.keyboard_arrow_down,
        color: AppColors.secondaryText,
      ),
      validator: validator,
      decoration: _inputDecoration(hint),
      dropdownColor: Colors.white,
      items: options
          .map(
            (option) => DropdownMenuItem<T>(
              value: option,
              child: Text(
                option.toString(),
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
      style: const TextStyle(fontSize: 14, color: AppColors.primaryText),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 14),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFDCE4F0)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.primary),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.error),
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
                  widget.isEditing ? 'Save changes' : 'Continue',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
        ),
      ),
    );
  }
}
