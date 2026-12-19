import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../controllers/auth_controller.dart';
import '../routes/app_routes.dart';
import '../theme/app_colors.dart';
import '../widgets/auth_header.dart';
import '../widgets/auth_tabs.dart';
import '../widgets/custom_button.dart';
import '../widgets/custom_textfield.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _universityController = TextEditingController();
  final _authController = AuthController();

  String? _degreeProgram;
  String? _semester;
  bool _hidePassword = true;
  bool _hideConfirmPassword = true;
  bool _acceptedTerms = false;
  bool _loading = false;

  final List<String> _degreeOptions = [
    'BS Computer Science',
    'BS Software Engineering',
    'BS Information Technology',
    'BS Electrical Engineering',
    'MS Computer Science',
    'MS Software Engineering',
    'PhD',
    'Other',
  ];

  final List<String> _semesterOptions = [
    '1st Semester',
    '2nd Semester',
    '3rd Semester',
    '4th Semester',
    '5th Semester',
    '6th Semester',
    '7th Semester',
    '8th Semester',
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _universityController.dispose();
    super.dispose();
  }

  Future<void> _createAccount() async {
    if (!_formKey.currentState!.validate()) return;
    if (_passwordController.text != _confirmPasswordController.text) {
      _showMessage('Passwords do not match.');
      return;
    }
    if (_degreeProgram == null || _semester == null) {
      _showMessage('Select your degree program and semester.');
      return;
    }
    if (!_acceptedTerms) {
      _showMessage('Please accept the Terms of Service and Privacy Policy.');
      return;
    }

    setState(() => _loading = true);
    final error = await _authController.signUp(
      fullName: _nameController.text,
      email: _emailController.text,
      password: _passwordController.text,
      university: _universityController.text,
      degreeProgram: _degreeProgram!,
      currentSemester: _semester!,
    );
    if (!mounted) return;
    setState(() => _loading = false);
    if (error != null && _authController.currentUser == null) {
      _showMessage(error);
    } else {
      context.go(AppRoutes.profileSetup);
      _showMessage(error ?? 'Your account is ready. Welcome to UniMate AI!');
    }
  }

  Future<void> _signInWithGoogle() async {
    setState(() => _loading = true);
    final error = await _authController.signInWithGoogle();
    if (!mounted) return;
    setState(() => _loading = false);
    if (error != null && _authController.currentUser == null) {
      _showMessage(error);
    } else if (_authController.currentUser != null) {
      context.go(
        _authController.isProfileCompleted
            ? AppRoutes.dashboard
            : AppRoutes.profileSetup,
      );
      if (error != null) {
        _showMessage(error);
      } else if (_authController.profileError != null) {
        _showMessage(_authController.profileError!);
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  String? _required(String? value) {
    if (value == null || value.trim().isEmpty) return 'This field is required.';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AuthHeader(),
                const SizedBox(height: 28),
                Text(
                  'Create your account',
                  style: textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryText,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Start your academic journey with UniMate AI.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.secondaryText,
                  ),
                ),
                const SizedBox(height: 26),
                const AuthTabs(selectedSignIn: false),
                const SizedBox(height: 22),
                CustomTextField(
                  controller: _nameController,
                  label: 'Full name',
                  hint: 'Your full name',
                  prefixIcon: Icons.person_outline,
                  validator: _required,
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: _emailController,
                  label: 'University email address',
                  hint: 'you@university.edu',
                  keyboardType: TextInputType.emailAddress,
                  prefixIcon: Icons.mail_outline,
                  validator: (value) {
                    if (value == null || !_authController.isValidEmail(value)) {
                      return 'Enter a valid email address.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: _passwordController,
                  label: 'Password',
                  hint: 'At least 6 characters',
                  prefixIcon: Icons.lock_outline,
                  obscureText: _hidePassword,
                  suffixIcon: _visibilityButton(
                    _hidePassword,
                    () => setState(() => _hidePassword = !_hidePassword),
                  ),
                  validator: (value) {
                    if (value == null || value.length < 6) {
                      return 'Use at least 6 characters.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: _confirmPasswordController,
                  label: 'Confirm password',
                  hint: 'Enter your password again',
                  prefixIcon: Icons.lock_outline,
                  obscureText: _hideConfirmPassword,
                  suffixIcon: _visibilityButton(
                    _hideConfirmPassword,
                    () => setState(
                      () => _hideConfirmPassword = !_hideConfirmPassword,
                    ),
                  ),
                  validator: _required,
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: _universityController,
                  label: 'University name',
                  hint: 'Your university',
                  prefixIcon: Icons.account_balance_outlined,
                  validator: _required,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _degreeProgram,
                  decoration: const InputDecoration(
                    labelText: 'Degree program',
                  ),
                  items: _degreeOptions
                      .map(
                        (program) => DropdownMenuItem(
                          value: program,
                          child: Text(program),
                        ),
                      )
                      .toList(),
                  onChanged: (value) => setState(() => _degreeProgram = value),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _semester,
                  decoration: const InputDecoration(
                    labelText: 'Current semester',
                  ),
                  items: _semesterOptions
                      .map(
                        (semester) => DropdownMenuItem(
                          value: semester,
                          child: Text(semester),
                        ),
                      )
                      .toList(),
                  onChanged: (value) => setState(() => _semester = value),
                ),
                const SizedBox(height: 12),
                CheckboxListTile(
                  value: _acceptedTerms,
                  onChanged: (value) =>
                      setState(() => _acceptedTerms = value ?? false),
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: const Text(
                    'I agree to the Terms of Service and Privacy Policy.',
                    style: TextStyle(fontSize: 13),
                  ),
                ),
                const SizedBox(height: 10),
                CustomButton(
                  label: 'Create Account',
                  isLoading: _loading,
                  onPressed: _createAccount,
                ),
                const SizedBox(height: 16),
                CustomButton(
                  label: 'Continue with Google',
                  isOutlined: true,
                  showGoogleLogo: true,
                  isLoading: _loading,
                  onPressed: _signInWithGoogle,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _visibilityButton(bool hidden, VoidCallback onPressed) {
    return IconButton(
      onPressed: onPressed,
      icon: Icon(
        hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined,
      ),
    );
  }
}
