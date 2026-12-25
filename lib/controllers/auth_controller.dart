import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../models/student_model.dart';
import '../services/account_service.dart';

class AuthController {
  AuthController({AccountService? accountService})
    : _accountService = accountService ?? AccountService();

  final AccountService _accountService;
  StudentModel? _studentProfile;
  String? _profileError;

  User? get currentUser => _accountService.currentUser;
  StudentModel? get studentProfile => _studentProfile;
  String? get profileError => _profileError;
  bool get isProfileCompleted => _studentProfile?.profileCompleted ?? false;

  Stream<User?> get authenticationChanges =>
      _accountService.authenticationChanges;

  Future<StudentModel?> loadCurrentStudentProfile({
    bool withPhoto = false,
  }) async {
    final user = currentUser;
    if (user == null) return null;
    await _loadStudentProfile(user.id, withPhoto: withPhoto);
    return _studentProfile;
  }

  bool isValidEmail(String email) {
    return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email.trim());
  }

  Future<String?> signIn(String email, String password) async {
    if (!isValidEmail(email)) return 'Enter a valid email address.';
    if (password.isEmpty) return 'Enter your password.';

    try {
      final result = await _accountService.signIn(email, password);
      final user = result.user;
      if (user != null) {
        await _loadStudentProfile(user.id);
      }
      return null;
    } on AuthException catch (error) {
      return authError(error);
    } catch (_) {
      return 'Could not sign in. Check your internet connection and try again.';
    }
  }

  Future<String?> signUp({
    required String fullName,
    required String email,
    required String password,
    required String university,
    required String degreeProgram,
    required String currentSemester,
  }) async {
    if (fullName.trim().isEmpty || university.trim().isEmpty) {
      return 'Complete all required fields.';
    }
    if (!isValidEmail(email)) {
      return 'Enter a valid email address.';
    }
    if (password.length < 8) {
      return 'Use a password with at least 8 characters.';
    }

    try {
      final result = await _accountService.signUp(email, password, {
        'full_name': fullName.trim(),
        'university': university.trim(),
        'degreeProgram': degreeProgram,
        'currentSemester': currentSemester,
      });
      final user = result.user;
      if (user == null) {
        return 'Account could not be created. Please try again.';
      }

      if (user.identities?.isEmpty == true) {
        return _getAuthError('email_exists');
      }
      if (result.session == null) {
        return 'Check your inbox to confirm your email, then sign in.';
      }
      await _accountService.createStudentIfMissing(
        StudentModel(
          uid: user.id,
          fullName: fullName.trim(),
          email: email.trim(),
          university: university.trim(),
          degreeProgram: degreeProgram,
          currentSemester: currentSemester,
        ),
      );
      _studentProfile = StudentModel(
        uid: user.id,
        fullName: fullName.trim(),
        email: email.trim(),
        university: university.trim(),
        degreeProgram: degreeProgram,
        currentSemester: currentSemester,
      );
      return null;
    } on AuthException catch (error) {
      return authError(error);
    } catch (_) {
      return currentUser == null
          ? 'Could not create an account. Check your connection and try again.'
          : 'Account created. Sign in again to finish your profile.';
    }
  }

  Future<String?> signInWithGoogle() async {
    try {
      final result = await _accountService.signInWithGoogle();
      final user = result?.user;
      if (user != null) {
        await _loadStudentProfile(user.id);
      }
      return null;
    } on AuthException catch (error) {
      return authError(error);
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) return null;
      return 'Google sign-in is unavailable. Please use email and password.';
    } catch (_) {
      return 'Could not sign in with Google. Try again or use email and password.';
    }
  }

  Future<String?> resetPassword(String email) async {
    if (!isValidEmail(email)) return 'Enter a valid email address first.';
    try {
      await _accountService.sendPasswordReset(email);
      return null;
    } on AuthException catch (error) {
      return authError(error);
    } catch (_) {
      return 'Could not send the reset email. Check your connection and try again.';
    }
  }

  Future<String?> resendConfirmation(String email) async {
    if (!isValidEmail(email)) return 'Enter a valid email address first.';
    try {
      await _accountService.resendConfirmation(email);
      return null;
    } on AuthException catch (error) {
      return authError(error);
    } catch (_) {
      return 'Could not resend the confirmation email. Try again later.';
    }
  }

  Future<String?> saveAcademicProfile({
    required String university,
    required String department,
    required String degree,
    required String semester,
    required String studentId,
  }) async {
    final user = currentUser;
    if (user == null) return 'Please sign in to save your profile.';

    final existingProfile =
        _studentProfile ??
        StudentModel(
          uid: user.id,
          fullName: (user.userMetadata?['full_name'] as String?) ?? '',
          email: user.email ?? '',
        );

    try {
      final updatedProfile = existingProfile.copyWith(
        university: university.trim(),
        department: department.trim(),
        degreeProgram: degree,
        currentSemester: semester,
        studentId: studentId.trim(),
        profileCompleted: true,
      );
      await _accountService.saveAcademicProfile(updatedProfile);
      _studentProfile = updatedProfile;
      _profileError = null;
      return null;
    } catch (_) {
      return 'Could not save your profile. Check your connection and try again.';
    }
  }

  Future<void> signOut() => _accountService.signOut();

  Future<String?> updateStudentProfile(StudentModel updated) async {
    final user = currentUser;
    if (user == null) return 'Please sign in to update your profile.';
    if (updated.uid != user.id ||
        updated.email.toLowerCase() != (user.email ?? '').toLowerCase()) {
      return 'Account details cannot be changed here.';
    }
    if (updated.fullName.trim().isEmpty ||
        updated.university.trim().isEmpty ||
        updated.department.trim().isEmpty ||
        updated.degreeProgram.trim().isEmpty ||
        updated.currentSemester.trim().isEmpty) {
      return 'Complete all required profile fields.';
    }
    try {
      await _accountService.saveAcademicProfile(updated);
      if (updated.fullName != (user.userMetadata?['full_name'] as String?)) {
        await Supabase.instance.client.auth.updateUser(
          UserAttributes(data: {'full_name': updated.fullName.trim()}),
        );
      }
      _studentProfile = updated;
      return null;
    } catch (_) {
      return 'Could not save your profile. Check your connection and try again.';
    }
  }

  Future<String?> uploadProfilePhoto(XFile path) async {
    final user = currentUser;
    final profile = _studentProfile;
    if (user == null || profile == null) return 'Please sign in first.';
    try {
      final url = await _accountService.uploadProfilePhoto(path);
      final updated = profile.copyWith(profilePhotoUrl: url);
      _studentProfile = updated;
      return null;
    } on StateError catch (error) {
      return error.message;
    } on StorageException catch (error) {
      return switch (error.statusCode) {
        '401' || '403' => 'Sign in again before uploading your photo.',
        '413' => 'Choose a photo smaller than 5 MB.',
        _ => 'Photo upload failed. Try a smaller PNG or JPEG.',
      };
    } catch (_) {
      return 'Profile photo could not be uploaded. Check your connection and try again.';
    }
  }

  Future<void> _loadStudentProfile(String uid, {bool withPhoto = false}) async {
    _profileError = null;
    try {
      _studentProfile = await _accountService.getStudentProfile(
        uid,
        withPhoto: withPhoto,
      );
    } catch (_) {
      _studentProfile = null;
      _profileError = 'Your account is signed in, but the student profile could not be loaded.';
    }
  }

  String authError(AuthException e) {
    if (e.message.toLowerCase().contains('already registered')) {
      return _getAuthError('email_exists');
    }
    if (e.statusCode == '429' || (e.code ?? '').contains('rate_limit')) {
      final seconds = RegExp(r'(\d+) seconds?').firstMatch(e.message)?[1];
      return seconds == null
          ? 'Email requests limited. Retry in 60 seconds. The server did not provide an exact reset time.'
          : 'Please wait $seconds seconds before retrying.';
    }
    return _getAuthError(e.code ?? '');
  }

  String _getAuthError(String code) {
    if (code == 'invalid_credentials') return 'Email or password is incorrect.';
    if (code == 'email_not_confirmed') {
      return 'Confirm your email before signing in.';
    }
    if (code == 'email_exists' ||
        code == 'user_already_exists' ||
        code == 'user_already_registered') {
      return 'This email is already registered. Please sign in or reset your password.';
    }
    if (code == 'over_email_send_rate_limit') {
      return 'Too many email requests. Please wait before trying again.';
    }
    if (code == 'provider_disabled' || code == 'validation_failed') {
      return 'This sign-in option is unavailable. Try email and password.';
    }
    return switch (code) {
      'email_address_invalid' =>
        'Use a valid email address that can receive verification emails.',
      'email_address_not_authorized' =>
        'Email delivery is limited to project members. Contact support.',
      'weak_password' => 'Choose a stronger password.',
      'over_request_rate_limit' => 'Please wait a moment before trying again.',
      _ => 'Authentication failed. Check your connection and try again.',
    };
  }
}
