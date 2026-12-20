import '../models/quiz_model.dart';
import '../services/quiz_service.dart';

class QuizController {
  QuizController({QuizService? service}) : _service = service ?? QuizService();
  final QuizService _service;
  List<QuizModel> quizzes = [];
  List<QuizAttemptModel> attempts = [];
  String? errorMessage;
  bool isLoading = true;

  Future<void> loadQuizzes() async {
    isLoading = true;
    errorMessage = null;
    try {
      quizzes = await _service.getQuizzes();
    } catch (_) {
      errorMessage = 'Quizzes could not be loaded.';
    }
    isLoading = false;
  }

  Future<void> loadAttempts() async {
    isLoading = true;
    errorMessage = null;
    try {
      attempts = await _service.getAttempts();
    } catch (_) {
      errorMessage = 'Quiz results could not be loaded.';
    }
    isLoading = false;
  }

  Future<QuizModel?> getQuiz(String id) => _service.getQuiz(id);
  Future<QuizAttemptModel?> getAttempt(String id) => _service.getAttempt(id);
  Future<String?> submit(QuizAttemptModel attempt) async {
    try {
      return await _service.saveAttempt(attempt);
    } catch (_) {
      return null;
    }
  }
}
