import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../models/student_model.dart';
import '../utils/app_constants.dart';

class FirebaseService {
  FirebaseAuth get _auth => FirebaseAuth.instance;
  FirebaseFirestore get _database => FirebaseFirestore.instance;

  User? get currentUser => _auth.currentUser;

  Stream<User?> get authenticationChanges => _auth.authStateChanges();

  Future<User?> getInitialUser() async {
    return _auth.authStateChanges().first;
  }

  Future<void> initialize() async {
    await Firebase.initializeApp();
    await GoogleSignIn.instance.initialize(
      serverClientId: AppConstants.googleServerClientId.isEmpty
          ? null
          : AppConstants.googleServerClientId,
    );
  }

  Future<UserCredential> signIn(String email, String password) {
    return _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<UserCredential> signUp(String email, String password) {
    return _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<UserCredential?> signInWithGoogle() async {
    try {
      final account = await GoogleSignIn.instance.authenticate();
      final token = account.authentication.idToken;
      if (token == null) {
        throw FirebaseAuthException(
          code: 'missing-google-token',
          message: 'Google sign-in is not configured yet.',
        );
      }

      final credential = GoogleAuthProvider.credential(idToken: token);
      final result = await _auth.signInWithCredential(credential);

      if (result.additionalUserInfo?.isNewUser == true && result.user != null) {
        final user = result.user!;
        await createStudentIfMissing(
          StudentModel(
            uid: user.uid,
            fullName: user.displayName ?? '',
            email: user.email ?? '',
          ),
        );
      } else if (result.user != null) {
        await getStudentProfile(result.user!.uid);
      }
      return result;
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) {
        return null;
      }
      rethrow;
    }
  }

  Future<void> createStudentIfMissing(StudentModel student) async {
    final document = _database.collection('students').doc(student.uid);
    final existingStudent = await document.get();
    if (!existingStudent.exists) {
      await document.set({
        ...student.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }

  Future<StudentModel?> getStudentProfile(String uid) async {
    final document = await _database.collection('students').doc(uid).get();
    if (!document.exists || document.data() == null) return null;
    return StudentModel.fromMap(document.data()!);
  }

  Future<void> sendPasswordReset(String email) {
    return _auth.sendPasswordResetEmail(email: email.trim());
  }

  Future<void> signOut() async {
    await _auth.signOut();
    await GoogleSignIn.instance.signOut();
  }
}
