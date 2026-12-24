import 'package:supabase_flutter/supabase_flutter.dart';

import 'student_store.dart';

import '../models/quiz_model.dart';

class QuizService {
  QuizService({StudentStore? store, GoTrueClient? auth})
    : _store = store ?? StudentStore.instance,
      _auth = auth ?? Supabase.instance.client.auth;
  final StudentStore _store;
  final GoTrueClient _auth;
  String get _uid {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Please sign in first.');
    return user.id;
  }

  StudentCollection get _quizzes => _store.scope(_uid).collection('quizzes');
  StudentCollection get _attempts =>
      _store.scope(_uid).collection('quiz_attempts');

  Future<List<QuizModel>> getQuizzes() async {
    final snapshot = await _quizzes.get();
    return snapshot.docs
        .map((doc) => QuizModel.fromMap(doc.id, doc.data()))
        .toList();
  }

  Future<QuizModel?> getQuiz(String id) async {
    final snapshot = await _quizzes.doc(id).get();
    if (!snapshot.exists || snapshot.data() == null) return null;
    return QuizModel.fromMap(snapshot.id, snapshot.data()!);
  }

  Future<QuizAttemptModel?> getAttempt(String id) async {
    final snapshot = await _attempts.doc(id).get();
    if (!snapshot.exists || snapshot.data() == null) return null;
    return QuizAttemptModel.fromMap(snapshot.id, snapshot.data()!);
  }

  Future<List<QuizAttemptModel>> getAttempts() async {
    final snapshot = await _attempts.get();
    return snapshot.docs
        .map((doc) => QuizAttemptModel.fromMap(doc.id, doc.data()))
        .toList()
      ..sort((a, b) => b.submittedAt.compareTo(a.submittedAt));
  }

  Future<String> saveAttempt(QuizAttemptModel attempt) async {
    final doc = _attempts.doc();
    final model = QuizAttemptModel(
      attemptId: doc.id,
      quizId: attempt.quizId,
      title: attempt.title,
      courseId: attempt.courseId,
      courseName: attempt.courseName,
      answers: attempt.answers,
      correctCount: attempt.correctCount,
      incorrectCount: attempt.incorrectCount,
      unansweredCount: attempt.unansweredCount,
      scorePercentage: attempt.scorePercentage,
      startedAt: attempt.startedAt,
      submittedAt: attempt.submittedAt,
      durationUsed: attempt.durationUsed,
      questions: attempt.questions,
    );
    await doc.set(model.toMap());
    return doc.id;
  }

  Future<String> saveQuiz(QuizModel quiz) async {
    final doc = _quizzes.doc();
    final data = quiz.toMap();
    data['quizId'] = doc.id;
    await doc.set(data);
    return doc.id;
  }
}
