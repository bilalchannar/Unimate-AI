import 'package:cloud_firestore/cloud_firestore.dart';

class QuizQuestionModel {
  const QuizQuestionModel({
    required this.questionId,
    required this.questionText,
    required this.options,
    required this.correctAnswer,
    required this.explanation,
    required this.topic,
    this.difficulty = 'Medium',
  });
  final String questionId;
  final String questionText;
  final List<String> options;
  final int correctAnswer;
  final String explanation;
  final String topic;
  final String difficulty;

  factory QuizQuestionModel.fromMap(String id, Map<String, dynamic> map) =>
      QuizQuestionModel(
        questionId: id,
        questionText: map['questionText'] as String? ?? '',
        options: (map['options'] as List<dynamic>? ?? const [])
            .map((item) => item.toString())
            .toList(),
        correctAnswer: (map['correctAnswer'] as num?)?.toInt() ?? 0,
        explanation: map['explanation'] as String? ?? '',
        topic: map['topic'] as String? ?? '',
        difficulty: map['difficulty'] as String? ?? 'Medium',
      );

  Map<String, dynamic> toMap() => {
    'questionId': questionId,
    'questionText': questionText,
    'options': options,
    'correctAnswer': correctAnswer,
    'explanation': explanation,
    'topic': topic,
    'difficulty': difficulty,
  };
}

class QuizModel {
  const QuizModel({
    required this.quizId,
    required this.title,
    required this.courseId,
    required this.courseName,
    required this.topic,
    required this.durationMinutes,
    required this.questions,
  });
  final String quizId;
  final String title;
  final String courseId;
  final String courseName;
  final String topic;
  final int durationMinutes;
  final List<QuizQuestionModel> questions;

  factory QuizModel.fromMap(String id, Map<String, dynamic> map) => QuizModel(
    quizId: id,
    title: map['title'] as String? ?? '',
    courseId: map['courseId'] as String? ?? '',
    courseName: map['courseName'] as String? ?? '',
    topic: map['topic'] as String? ?? '',
    durationMinutes: (map['durationMinutes'] as num?)?.toInt() ?? 10,
    questions: (map['questions'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(
          (item) => QuizQuestionModel.fromMap(
            item['questionId'] as String? ?? '',
            item,
          ),
        )
        .toList(),
  );

  Map<String, dynamic> toMap() => {
    'quizId': quizId,
    'title': title,
    'courseId': courseId,
    'courseName': courseName,
    'topic': topic,
    'durationMinutes': durationMinutes,
    'totalQuestions': questions.length,
    'questions': questions.map((question) => question.toMap()).toList(),
    'updatedAt': FieldValue.serverTimestamp(),
  };
}

class QuizAttemptModel {
  const QuizAttemptModel({
    required this.attemptId,
    required this.quizId,
    required this.title,
    required this.courseId,
    required this.courseName,
    required this.answers,
    required this.correctCount,
    required this.incorrectCount,
    required this.unansweredCount,
    required this.scorePercentage,
    required this.startedAt,
    required this.submittedAt,
    required this.durationUsed,
    required this.questions,
  });
  final String attemptId;
  final String quizId;
  final String title;
  final String courseId;
  final String courseName;
  final List<int?> answers;
  final int correctCount;
  final int incorrectCount;
  final int unansweredCount;
  final double scorePercentage;
  final DateTime startedAt;
  final DateTime submittedAt;
  final int durationUsed;
  final List<QuizQuestionModel> questions;

  factory QuizAttemptModel.fromMap(String id, Map<String, dynamic> map) {
    DateTime date(String key) => map[key] is Timestamp
        ? (map[key] as Timestamp).toDate()
        : DateTime.now();
    return QuizAttemptModel(
      attemptId: id,
      quizId: map['quizId'] as String? ?? '',
      title: map['title'] as String? ?? '',
      courseId: map['courseId'] as String? ?? '',
      courseName: map['courseName'] as String? ?? '',
      answers: (map['answers'] as List<dynamic>? ?? const [])
          .map((answer) => answer is num ? answer.toInt() : null)
          .toList(),
      correctCount: (map['correctCount'] as num?)?.toInt() ?? 0,
      incorrectCount: (map['incorrectCount'] as num?)?.toInt() ?? 0,
      unansweredCount: (map['unansweredCount'] as num?)?.toInt() ?? 0,
      scorePercentage: (map['scorePercentage'] as num?)?.toDouble() ?? 0,
      startedAt: date('startedAt'),
      submittedAt: date('submittedAt'),
      durationUsed: (map['durationUsed'] as num?)?.toInt() ?? 0,
      questions: (map['questions'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(
            (item) => QuizQuestionModel.fromMap(
              item['questionId'] as String? ?? '',
              item,
            ),
          )
          .toList(),
    );
  }

  factory QuizAttemptModel.fromAnswers({
    required String quizId,
    required String title,
    required String courseId,
    required String courseName,
    required List<QuizQuestionModel> questions,
    required List<int?> answers,
    required DateTime startedAt,
    required DateTime submittedAt,
  }) {
    var correct = 0;
    var unanswered = 0;
    for (var i = 0; i < questions.length; i++) {
      if (i >= answers.length || answers[i] == null) {
        unanswered++;
      } else if (answers[i] == questions[i].correctAnswer) {
        correct++;
      }
    }
    final incorrect = questions.length - correct - unanswered;
    final score = questions.isEmpty ? 0.0 : correct / questions.length * 100;
    return QuizAttemptModel(
      attemptId: '',
      quizId: quizId,
      title: title,
      courseId: courseId,
      courseName: courseName,
      answers: answers,
      correctCount: correct,
      incorrectCount: incorrect,
      unansweredCount: unanswered,
      scorePercentage: score,
      startedAt: startedAt,
      submittedAt: submittedAt,
      durationUsed: submittedAt.difference(startedAt).inSeconds,
      questions: questions,
    );
  }

  Map<String, dynamic> toMap({bool includeStartedAt = true}) => {
    'attemptId': attemptId,
    'quizId': quizId,
    'title': title,
    'courseId': courseId,
    'courseName': courseName,
    'answers': answers,
    'correctCount': correctCount,
    'incorrectCount': incorrectCount,
    'unansweredCount': unansweredCount,
    'scorePercentage': scorePercentage,
    if (includeStartedAt) 'startedAt': Timestamp.fromDate(startedAt),
    'submittedAt': Timestamp.fromDate(submittedAt),
    'durationUsed': durationUsed,
    'questions': questions.map((question) => question.toMap()).toList(),
  };
}
