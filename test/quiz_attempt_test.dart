import 'package:unimate_ai/views/weak_topics_screen.dart';
import 'package:unimate_ai/views/exam_report_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unimate_ai/models/quiz_model.dart';

void main() {
  test('scores correct, incorrect, and unanswered answers', () {
    const questions = [
      QuizQuestionModel(
        questionId: '1',
        questionText: 'First?',
        options: ['A', 'B'],
        correctAnswer: 1,
        explanation: '',
        topic: 'Topic A',
      ),
      QuizQuestionModel(
        questionId: '2',
        questionText: 'Second?',
        options: ['A', 'B'],
        correctAnswer: 0,
        explanation: '',
        topic: 'Topic B',
      ),
      QuizQuestionModel(
        questionId: '3',
        questionText: 'Third?',
        options: ['A', 'B'],
        correctAnswer: 1,
        explanation: '',
        topic: 'Topic A',
      ),
    ];
    final startedAt = DateTime(2026, 1, 1, 10);
    final attempt = QuizAttemptModel.fromAnswers(
      quizId: 'quiz',
      title: 'Test',
      courseId: 'course',
      courseName: 'Course',
      questions: questions,
      answers: [1, 1, null],
      startedAt: startedAt,
      submittedAt: startedAt.add(const Duration(seconds: 45)),
    );

    expect(attempt.correctCount, 1);
    expect(attempt.incorrectCount, 1);
    expect(attempt.unansweredCount, 1);
    expect(attempt.scorePercentage, closeTo(33.333, 0.01));
    expect(attempt.durationUsed, 45);
    expect(examReadiness([]), isNull);
    expect(examReadiness([attempt]), closeTo(100 / 3, 0.001));
    expect(topicAccuracy([attempt]).map((t) => t.accuracy), [0, 50]);
  });
}
