import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../models/student_model.dart';
import '../services/firebase_service.dart';

class AuthController {
  AuthController({FirebaseService? firebaseService})
    : _firebaseService = firebaseService ?? FirebaseService();

  final FirebaseService _firebaseService;
  StudentModel? _studentProfile;
  String? _profileError;

  User? get currentUser => _firebaseService.currentUser;
  StudentModel? get studentProfile => _studentProfile;
  String? get profileError => _profileError;
  bool get isProfileCompleted => _studentProfile?.profileCompleted ?? false;

  Stream<User?> get authenticationChanges =>
      _firebaseService.authenticationChanges;

  Future<User?> getInitialUser() => _firebaseService.getInitialUser();

  Future<StudentModel?> loadCurrentStudentProfile() async {
    final user = currentUser;
    if (user == null) return null;
    await _loadStudentProfile(user.uid);
    return _studentProfile;
  }

  bool isValidEmail(String email) {
    return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email.trim());
  }

  Future<String?> signIn(String email, String password) async {
    if (!isValidEmail(email)) return 'Enter a valid university email address.';
    if (password.isEmpty) return 'Enter your password.';

    try {
      final result = await _firebaseService.signIn(email, password);
      final user = result.user;
      if (user != null) {
        await _loadStudentProfile(user.uid);
      }
      return null;
    } on FirebaseAuthException catch (error) {
      return _getAuthError(error.code);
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
      return 'Enter a valid university email address.';
    }
    if (password.length < 6) {
      return 'Use a password with at least 6 characters.';
    }

    try {
      final result = await _firebaseService.signUp(email, password);
      final user = result.user;
      if (user == null) {
        return 'Account could not be created. Please try again.';
      }

      await user.updateDisplayName(fullName.trim());
      await _firebaseService.createStudentIfMissing(
        StudentModel(
          uid: user.uid,
          fullName: fullName.trim(),
          email: email.trim(),
          university: university.trim(),
          degreeProgram: degreeProgram,
          currentSemester: currentSemester,
        ),
      );
      _studentProfile = StudentModel(
        uid: user.uid,
        fullName: fullName.trim(),
        email: email.trim(),
        university: university.trim(),
        degreeProgram: degreeProgram,
        currentSemester: currentSemester,
      );
      return null;
    } on FirebaseAuthException catch (error) {
      return _getAuthError(error.code);
    } catch (_) {
      return 'Account was created, but its profile could not be saved. Try again.';
    }
  }

  Future<String?> signInWithGoogle() async {
    try {
      final result = await _firebaseService.signInWithGoogle();
      final user = result?.user;
      if (user != null) {
        await _loadStudentProfile(user.uid);
      }
      return null;
    } on FirebaseAuthException catch (error) {
      return _getAuthError(error.code);
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) return null;
      return 'Google sign-in is not available. Check the Firebase setup.';
    } catch (_) {
      return 'Could not sign in with Google. Check the setup and internet connection.';
    }
  }

  Future<String?> resetPassword(String email) async {
    if (!isValidEmail(email)) return 'Enter a valid email address first.';
    try {
      await _firebaseService.sendPasswordReset(email);
      return null;
    } on FirebaseAuthException catch (error) {
      return _getAuthError(error.code);
    } catch (_) {
      return 'Could not send the reset email. Check your connection and try again.';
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
          uid: user.uid,
          fullName: user.displayName ?? '',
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
      await _firebaseService.saveAcademicProfile(updatedProfile);
      _studentProfile = updatedProfile;
      _profileError = null;
      return null;
    } catch (_) {
      return 'Could not save your profile. Check your connection and try again.';
    }
  }

  Future<void> signOut() => _firebaseService.signOut();

  Future<String?> updateStudentProfile(StudentModel updated) async {
    final user = currentUser;
    if (user == null) return 'Please sign in to update your profile.';
    if (updated.uid != user.uid ||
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
      await _firebaseService.saveAcademicProfile(updated);
      if (updated.fullName != user.displayName) {
        await user.updateDisplayName(updated.fullName.trim());
      }
      _studentProfile = updated;
      return null;
    } catch (_) {
      return 'Could not save your profile. Check your connection and try again.';
    }
  }

  Future<String?> uploadProfilePhoto(String path) async {
    final user = currentUser;
    final profile = _studentProfile;
    if (user == null || profile == null) return 'Please sign in first.';
    try {
      final url = await _firebaseService.uploadProfilePhoto(path);
      final updated = profile.copyWith(profilePhotoUrl: url);
      _studentProfile = updated;
      return null;
    } catch (_) {
      return 'Profile photo could not be uploaded. Check Firebase Storage rules.';
    }
  }

  Future<void> _loadStudentProfile(String uid) async {
    _profileError = null;
    try {
      _studentProfile = await _firebaseService.getStudentProfile(uid);
    } catch (_) {
      _studentProfile = null;
      _profileError = 'Your account is signed in, but the student profile could not be loaded.';
    }
  }

  String _getAuthError(String code) {
    if (code == 'invalid-email') return 'That email address is not valid.';
    if (code == 'user-not-found' || code == 'invalid-credential') {
      return 'Email or password is incorrect.';
    }
    if (code == 'wrong-password') return 'Email or password is incorrect.';
    if (code == 'email-already-in-use') {
      return 'An account already exists for this email.';
    }
    if (code == 'weak-password') return 'Choose a stronger password.';
    if (code == 'network-request-failed') {
      return 'Network error. Check your internet connection.';
    }
    if (code == 'operation-not-allowed') {
      return 'This sign-in method is not enabled in Firebase yet.';
    }
    if (code == 'missing-google-token') {
      return 'Google sign-in needs its Firebase OAuth setup to be completed.';
    }
    return 'Something went wrong. Please try again.';
  }
}
