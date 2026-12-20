import 'package:cloud_firestore/cloud_firestore.dart';

class StudyBlockModel {
  const StudyBlockModel({
    required this.blockId,
    required this.courseId,
    required this.courseName,
    required this.courseCode,
    required this.topic,
    required this.date,
    required this.startTime,
    required this.durationMinutes,
    required this.priority,
    this.isCompleted = false,
  });
  final String blockId;
  final String courseId;
  final String courseName;
  final String courseCode;
  final String topic;
  final DateTime date;
  final String startTime;
  final int durationMinutes;
  final String priority;
  final bool isCompleted;

  factory StudyBlockModel.fromMap(Map<String, dynamic> map) => StudyBlockModel(
    blockId: map['blockId'] as String? ?? '',
    courseId: map['courseId'] as String? ?? '',
    courseName: map['courseName'] as String? ?? '',
    courseCode: map['courseCode'] as String? ?? '',
    topic: map['topic'] as String? ?? '',
    date: map['date'] is Timestamp
        ? (map['date'] as Timestamp).toDate()
        : DateTime.now(),
    startTime: map['startTime'] as String? ?? '4:00 PM',
    durationMinutes: (map['durationMinutes'] as num?)?.toInt() ?? 60,
    priority: map['priority'] as String? ?? 'Medium',
    isCompleted: map['isCompleted'] as bool? ?? false,
  );

  Map<String, dynamic> toMap() => {
    'blockId': blockId,
    'courseId': courseId,
    'courseName': courseName,
    'courseCode': courseCode,
    'topic': topic,
    'date': Timestamp.fromDate(date),
    'startTime': startTime,
    'durationMinutes': durationMinutes,
    'priority': priority,
    'isCompleted': isCompleted,
  };
}

class StudyPlanModel {
  const StudyPlanModel({
    required this.planId,
    required this.weekStartDate,
    required this.availableHoursPerWeek,
    required this.blocks,
    required this.priorities,
    required this.generatedAt,
  });
  final String planId;
  final DateTime weekStartDate;
  final int availableHoursPerWeek;
  final List<StudyBlockModel> blocks;
  final List<String> priorities;
  final DateTime generatedAt;
  int get totalStudyMinutes =>
      blocks.fold(0, (total, block) => total + block.durationMinutes);

  factory StudyPlanModel.fromMap(String id, Map<String, dynamic> map) =>
      StudyPlanModel(
        planId: id,
        weekStartDate: map['weekStartDate'] is Timestamp
            ? (map['weekStartDate'] as Timestamp).toDate()
            : DateTime.now(),
        availableHoursPerWeek:
            (map['availableHoursPerWeek'] as num?)?.toInt() ?? 0,
        blocks: (map['blocks'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(StudyBlockModel.fromMap)
            .toList(),
        priorities: (map['priorities'] as List<dynamic>? ?? const [])
            .map((value) => value.toString())
            .toList(),
        generatedAt: map['generatedAt'] is Timestamp
            ? (map['generatedAt'] as Timestamp).toDate()
            : DateTime.now(),
      );

  Map<String, dynamic> toMap() => {
    'planId': planId,
    'weekStartDate': Timestamp.fromDate(weekStartDate),
    'availableHoursPerWeek': availableHoursPerWeek,
    'totalStudyBlocks': blocks.length,
    'totalStudyMinutes': totalStudyMinutes,
    'blocks': blocks.map((block) => block.toMap()).toList(),
    'priorities': priorities,
    'generatedAt': FieldValue.serverTimestamp(),
  };
}
