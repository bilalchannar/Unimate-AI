import 'package:supabase_flutter/supabase_flutter.dart';

import 'student_store.dart';

import 'package:image_picker/image_picker.dart';

import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../config/supabase_config.dart';
import '../controllers/study_chat_controller.dart';
import '../models/student_model.dart';

class AccountService {
  String get _redirect => kIsWeb
      ? Uri.base.resolve('/').toString()
      : 'com.unimateai.app://auth-callback';
  GoTrueClient get _auth => Supabase.instance.client.auth;
  StudentStore get _database => StudentStore.instance;

  User? get currentUser => _auth.currentUser;

  Stream<User?> get authenticationChanges =>
      _auth.onAuthStateChange.map((event) => event.session?.user);

  static bool _googleReady = false;

  /// Google sign-in is set up when it is first needed, not at every start.
  Future<void> _prepareGoogle() async {
    if (_googleReady) return;
    await GoogleSignIn.instance.initialize(
      serverClientId: SupabaseConfig.googleWebClientId,
    );
    _googleReady = true;
  }

  static bool interactiveLogin = false;

  /// True after a reset link was opened, until the new password is set.
  static bool passwordRecovery = false;

  /// The last signed photo link. A new link would download the photo again.
  static ({String path, String url, DateTime until})? _photo;

  /// Google-only students have no password to confirm.
  bool get needsCurrentPassword {
    final providers = currentUser?.appMetadata['providers'];
    return !passwordRecovery &&
        (providers is! List || providers.contains('email'));
  }

  /// Throws an [AuthException] when [current] is not the present password.
  Future<void> changePassword(String password, {String? current}) async {
    if (current != null) {
      await _auth
          .signInWithPassword(email: currentUser?.email, password: current)
          .timeout(SupabaseConfig.wait);
    }
    await _auth
        .updateUser(
          UserAttributes(password: password, currentPassword: current),
        )
        .timeout(SupabaseConfig.wait);
    passwordRecovery = false;
  }

  Future<AuthResponse> signIn(String email, String password) async {
    interactiveLogin = true;
    try {
      return await _auth
          .signInWithPassword(email: email.trim(), password: password)
          .timeout(SupabaseConfig.wait);
    } finally {
      interactiveLogin = false;
    }
  }

  Future<AuthResponse> signUp(
    String email,
    String password,
    Map<String, dynamic> data,
  ) {
    return _auth
        .signUp(
          email: email.trim(),
          password: password,
          data: data,
          emailRedirectTo: _redirect,
        )
        .timeout(SupabaseConfig.wait);
  }

  Future<AuthResponse?> signInWithGoogle() async {
    interactiveLogin = true;
    try {
      if (kIsWeb) {
        await _auth.signInWithOAuth(
          OAuthProvider.google,
          redirectTo: _redirect,
          queryParams: const {'prompt': 'select_account'},
        );
        return null;
      }
      await _prepareGoogle();
      final account = await GoogleSignIn.instance.authenticate();
      final token = account.authentication.idToken;
      if (token == null) {
        throw const AuthException('Google did not return a token.');
      }
      final result = await _auth
          .signInWithIdToken(provider: OAuthProvider.google, idToken: token)
          .timeout(SupabaseConfig.wait);

      if (result.user != null) {
        final user = result.user!;
        await createStudentIfMissing(
          StudentModel(
            uid: user.id,
            fullName: (user.userMetadata?['full_name'] as String?) ?? '',
            email: user.email ?? '',
          ),
        );
      }
      return result;
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) {
        return null;
      }
      rethrow;
    } finally {
      interactiveLogin = false;
    }
  }

  Future<void> createStudentIfMissing(StudentModel student) async {
    final document = _database.collection('students').doc(student.uid);
    final existingStudent = await document.get();
    if (!existingStudent.exists) {
      await document.set({...student.toMap(), 'createdAt': DateTime.now()});
    }
  }

  /// The link to the photo costs a request of its own, so only the screen that
  /// shows the photo asks for it.
  Future<StudentModel?> getStudentProfile(
    String uid, {
    bool withPhoto = false,
  }) async {
    final document = await _database.collection('students').doc(uid).get();
    if (!document.exists || document.data() == null) return null;
    final data = document.data()!;
    final path = data['photoPath'];
    data['profilePhotoUrl'] = '';
    if (withPhoto && path is String && path.startsWith('$uid/profile/')) {
      try {
        data['profilePhotoUrl'] = await _photoUrl(path);
      } catch (_) {
        // The profile is still useful without its photo.
      }
    }
    return StudentModel.fromMap(data);
  }

  Future<String> _photoUrl(String path) async {
    final known = _photo;
    if (known != null &&
        known.path == path &&
        known.until.isAfter(DateTime.now())) {
      return known.url;
    }
    final url = await _bucket
        .createSignedUrl(path, 3600)
        .timeout(SupabaseConfig.wait);
    _photo = (
      path: path,
      url: url,
      until: DateTime.now().add(const Duration(minutes: 50)),
    );
    return url;
  }

  Future<void> saveAcademicProfile(StudentModel student) async {
    final document = _database.collection('students').doc(student.uid);
    final existingProfile = await document.get();
    final profileData = <String, dynamic>{
      if (!existingProfile.exists)
        ...student.toMap()
      else ...{
        'fullName': student.fullName,
        'department': student.department,
        'university': student.university,
        'studentId': student.studentId,
        'currentSemester': student.currentSemester,
        'degreeProgram': student.degreeProgram,
        'profileCompleted': student.profileCompleted,
      },
      'updatedAt': DateTime.now(),
    };

    if (!existingProfile.exists) {
      profileData['createdAt'] = DateTime.now();
    }

    await document.set(profileData, merge: true);
  }

  StorageFileApi get _bucket =>
      Supabase.instance.client.storage.from("unimate-files");
  Future<String> uploadProfilePhoto(XFile file) async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Please sign in first.');
    if (await file.length() > 5 * 1024 * 1024) {
      throw StateError('Choose a photo smaller than 5 MB.');
    }
    final bytes = await file.readAsBytes();
    final png =
        bytes.length > 8 &&
        listEquals(bytes.take(8).toList(), [137, 80, 78, 71, 13, 10, 26, 10]);
    final jpg =
        bytes.length > 3 &&
        bytes[0] == 255 &&
        bytes[1] == 216 &&
        bytes[2] == 255;
    if (!png && !jpg) throw StateError('Choose a PNG or JPEG image.');
    final extension = png ? 'png' : 'jpg';
    final contentType = png ? 'image/png' : 'image/jpeg';
    final uid = user.id;
    final key = '$uid/profile/avatar.$extension';
    await _bucket
        .uploadBinary(
          key,
          bytes,
          fileOptions: FileOptions(upsert: true, contentType: contentType),
        )
        .timeout(SupabaseConfig.fileWait);
    _photo = null;
    await _database.collection('students').doc(uid).set({
      'photoPath': key,
    }, merge: true);
    return _photoUrl(key);
  }

  Future<void> sendPasswordReset(String email) {
    return _auth
        .resetPasswordForEmail(email.trim(), redirectTo: _redirect)
        .timeout(SupabaseConfig.wait);
  }

  Future<void> resendConfirmation(String email) => _auth
      .resend(
        type: OtpType.signup,
        email: email.trim(),
        emailRedirectTo: _redirect,
      )
      .timeout(SupabaseConfig.wait);

  static void clearSessionState() {
    passwordRecovery = false;
    _photo = null;
  }

  Future<void> signOut() async {
    final uid = _auth.currentUser?.id;
    try {
      await _auth.signOut().timeout(SupabaseConfig.wait);
    } catch (_) {
      // Without a connection the session still leaves this device.
      if (_auth.currentUser != null) rethrow;
    }
    clearSessionState();
    if (uid != null) await StudyChatController.instance.forget(uid);
    if (!kIsWeb) {
      try {
        await _prepareGoogle();
        await GoogleSignIn.instance.signOut();
      } catch (_) {
        // Supabase already ended the session.
      }
    }
  }
}
