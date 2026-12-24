import 'package:supabase_flutter/supabase_flutter.dart';

import 'student_store.dart';

import '../models/ai_material_model.dart';
import '../models/quiz_model.dart';
import 'api_service.dart';
import 'quiz_service.dart';

class AiMaterialService {
  AiMaterialService({
    ApiService? api,
    StudentStore? store,
    GoTrueClient? auth,
    QuizService? quizzes,
  }) : _api = api ?? ApiService(),
       _store = store ?? StudentStore.instance,
       _auth = auth ?? Supabase.instance.client.auth,
       _quizzes = quizzes ?? QuizService();

  final ApiService _api;
  final StudentStore _store;
  final GoTrueClient _auth;
  final QuizService _quizzes;

  String get _uid {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Please sign in first.');
    return user.id;
  }

  Future<AiMaterialResult> generateContent({
    required String filePath,
    required String fileName,
    required String courseId,
    required String courseName,
    required String mode,
    String? resourceId,
    String? topic,
    String summaryType = 'Short',
    int questionCount = 10,
    String difficulty = 'Medium',
  }) async {
    final response = await _api.processPdf(
      filePath: filePath,
      fileName: fileName,
      courseId: courseId,
      courseName: courseName,
      mode: mode,
      resourceId: resourceId,
      topic: topic,
      summaryType: summaryType,
      questionCount: questionCount,
      difficulty: difficulty,
    );
    if (mode == 'mcq') {
      final questions = _validatedQuestions(
        response['questions'],
        difficulty,
        questionCount,
      );
      final quiz = QuizModel(
        quizId: '',
        title: fileName.replaceAll(RegExp(r'\.pdf$', caseSensitive: false), ''),
        courseId: courseId,
        courseName: courseName,
        topic: response['topic'] as String? ?? 'PDF material',
        durationMinutes: (questions.length * 2).clamp(5, 60),
        questions: questions,
      );
      final id = await _quizzes.saveQuiz(quiz);
      return AiMaterialResult(
        documentTitle: quiz.title,
        courseId: courseId,
        courseName: courseName,
        resourceName: fileName,
        readingMinutes: 0,
        shortSummary: '',
        detailedSummary: '',
        keyPoints: [],
        definitions: [],
        shortNotes: [],
        detailedNotes: [],
        quizId: id,
      );
    }
    final result = AiMaterialResult.fromMap(response);
    if (mode == 'summary' &&
        (result.keyPoints.isEmpty ||
            result.shortSummary.trim().isEmpty ||
            result.detailedSummary.trim().isEmpty)) {
      throw const FormatException(
        'The document did not contain enough readable text for a summary.',
      );
    }
    if (result.courseId != courseId || result.documentTitle.isEmpty) {
      throw const FormatException(
        'The AI response did not match the selected course document.',
      );
    }
    if (mode == 'notes' && result.detailedNotes.isEmpty) {
      throw const FormatException('No topic notes were returned for this PDF.');
    }
    return result;
  }

  List<QuizQuestionModel> _validatedQuestions(
    dynamic raw,
    String difficulty,
    int requestedCount,
  ) {
    if (raw is! List || raw.isEmpty) {
      throw const FormatException(
        'The PDF did not contain enough material to generate questions.',
      );
    }
    if (raw.length != requestedCount) {
      throw const FormatException(
        'The AI returned a different number of questions. Please try again.',
      );
    }
    final result = <QuizQuestionModel>[];
    final seen = <String>{};
    for (var index = 0; index < raw.length; index++) {
      final item = raw[index];
      if (item is! Map<String, dynamic>) {
        throw const FormatException('The AI returned an invalid question.');
      }
      final questionText = (item['questionText'] as String? ?? '').trim();
      final options = (item['options'] as List<dynamic>? ?? const [])
          .map((option) => option.toString().trim())
          .toList();
      final correctAnswer = (item['correctAnswer'] as num?)?.toInt() ?? -1;
      final explanation = (item['explanation'] as String? ?? '').trim();
      final topic = (item['topic'] as String? ?? '').trim();
      if (questionText.isEmpty ||
          options.length != 4 ||
          options.any((option) => option.isEmpty) ||
          options.map((option) => option.toLowerCase()).toSet().length != 4 ||
          correctAnswer < 0 ||
          correctAnswer > 3 ||
          explanation.isEmpty ||
          topic.isEmpty) {
        throw const FormatException(
          'A generated question did not pass validation. Please try again.',
        );
      }
      if (!seen.add(questionText.toLowerCase())) {
        throw const FormatException(
          'The PDF produced duplicate questions. Please try again.',
        );
      }
      result.add(
        QuizQuestionModel(
          questionId: 'q_$index',
          questionText: questionText,
          options: options,
          correctAnswer: correctAnswer,
          explanation: explanation,
          topic: topic,
          difficulty: difficulty,
        ),
      );
    }
    return result;
  }

  Future<List<SavedMaterial>> loadSaved() async {
    final store = _store.scope(_uid);
    final (notes, summaries) = await (
      store.collection('saved_notes').get(),
      store.collection('saved_summaries').get(),
    ).wait;
    final oldest = DateTime.fromMillisecondsSinceEpoch(0);
    return [
      for (final row in notes.docs)
        SavedMaterial.fromMap(row.id, row.data(), isSummary: false),
      for (final row in summaries.docs)
        SavedMaterial.fromMap(row.id, row.data(), isSummary: true),
    ]..sort((a, b) => (b.savedAt ?? oldest).compareTo(a.savedAt ?? oldest));
  }

  Future<void> deleteSaved(SavedMaterial item) => _store
      .scope(_uid)
      .collection(item.isSummary ? 'saved_summaries' : 'saved_notes')
      .doc(item.id)
      .delete();

  Future<void> saveSummary(AiMaterialResult result, String type) async {
    final collection = _store.scope(_uid).collection('saved_summaries');
    final doc = collection.doc(
      Uri.encodeComponent('${result.courseId}|${result.resourceName}|$type'),
    );
    final existing = await doc.get();
    final data = <String, dynamic>{
      'summaryId': doc.id,
      'courseId': result.courseId,
      'courseName': result.courseName,
      'resourceName': result.resourceName,
      'documentTitle': result.documentTitle,
      'summaryType': type,
      'summary': type == 'Short' ? result.shortSummary : result.detailedSummary,
      'keyPoints': result.keyPoints,
      'definitions': result.definitions
          .map((item) => {'term': item.term, 'definition': item.definition})
          .toList(),
      'updatedAt': DateTime.now(),
    };
    if (!existing.exists) data['createdAt'] = DateTime.now();
    await doc.set(data, merge: true);
  }

  Future<void> saveNotes(AiMaterialResult result, String type) async {
    final collection = _store.scope(_uid).collection('saved_notes');
    final doc = collection.doc(
      Uri.encodeComponent('${result.courseId}|${result.resourceName}|$type'),
    );
    final existing = await doc.get();
    final topics = (type == 'Short' ? result.shortNotes : result.detailedNotes)
        .map((topic) => topic.toMap())
        .toList();
    final data = <String, dynamic>{
      'notesId': doc.id,
      'courseId': result.courseId,
      'courseName': result.courseName,
      'resourceName': result.resourceName,
      'documentTitle': result.documentTitle,
      'notesType': type,
      'topics': topics,
      'updatedAt': DateTime.now(),
    };
    if (!existing.exists) data['createdAt'] = DateTime.now();
    await doc.set(data, merge: true);
  }
}
