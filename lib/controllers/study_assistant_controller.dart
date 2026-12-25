import '../services/api_service.dart';
import '../services/course_service.dart';
import '../services/quiz_service.dart';

class StudyAssistantController {
  StudyAssistantController({
    ApiService? api,
    CourseService? courses,
    QuizService? quizzes,
  }) : _api = api ?? ApiService(),
       _courses = courses ?? CourseService(),
       _quizzes = quizzes ?? QuizService();
  final ApiService _api;
  final CourseService _courses;
  final QuizService _quizzes;

  Future<String> ask({
    required String message,
    required String language,
    required List<Map<String, String>> history,
  }) async {
    final (courses, attempts) = await (
      _courses.getCourses(),
      _quizzes.getAttempts(),
    ).wait;
    final topics = <String, List<int>>{};
    for (final attempt in attempts) {
      for (var index = 0; index < attempt.questions.length; index++) {
        final question = attempt.questions[index];
        if (question.topic.isEmpty) continue;
        final stats = topics.putIfAbsent(
          '${attempt.courseName}: ${question.topic}',
          () => [0, 0],
        );
        stats[1]++;
        if (index < attempt.answers.length &&
            attempt.answers[index] == question.correctAnswer) {
          stats[0]++;
        }
      }
    }
    final weakTopics = topics.entries
        .where((entry) => entry.value[0] / entry.value[1] < .8)
        .map(
          (entry) =>
              '${entry.key} (${(entry.value[0] / entry.value[1] * 100).round()}% accuracy)',
        )
        .toList();
    final context = [
      ...courses.map((course) => '${course.courseName} (${course.courseCode})'),
      if (weakTopics.isNotEmpty)
        'Topics needing review: ${weakTopics.join(', ')}',
    ];
    final response = await _api.sendStudyQuestion(
      message: message,
      language: language,
      history: history,
      courseContext: context,
    );
    return response['reply'] as String;
  }
}
