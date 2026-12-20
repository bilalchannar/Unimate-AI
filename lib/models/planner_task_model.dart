import 'package:cloud_firestore/cloud_firestore.dart';

class PlannerTaskModel {
  const PlannerTaskModel({
    required this.taskId,
    required this.title,
    required this.description,
    required this.taskType,
    required this.courseId,
    required this.courseName,
    required this.courseCode,
    required this.dueDate,
    required this.dueTime,
    required this.priority,
    this.isCompleted = false,
  });

  final String taskId;
  final String title;
  final String description;
  final String taskType;
  final String courseId;
  final String courseName;
  final String courseCode;
  final DateTime dueDate;
  final String dueTime;
  final String priority;
  final bool isCompleted;

  factory PlannerTaskModel.fromMap(String id, Map<String, dynamic> map) {
    final date = map['dueDate'];
    return PlannerTaskModel(
      taskId: id,
      title: map['title'] as String? ?? '',
      description: map['description'] as String? ?? '',
      taskType: map['taskType'] as String? ?? 'Assignment',
      courseId: map['courseId'] as String? ?? '',
      courseName: map['courseName'] as String? ?? '',
      courseCode: map['courseCode'] as String? ?? '',
      dueDate: date is Timestamp ? date.toDate() : DateTime.now(),
      dueTime: map['dueTime'] as String? ?? '',
      priority: map['priority'] as String? ?? 'Medium',
      isCompleted: map['isCompleted'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toMap({bool includeCreatedAt = false}) {
    final data = <String, dynamic>{
      'taskId': taskId,
      'title': title.trim(),
      'description': description.trim(),
      'taskType': taskType,
      'courseId': courseId,
      'courseName': courseName,
      'courseCode': courseCode,
      'dueDate': Timestamp.fromDate(dueDate),
      'dueTime': dueTime,
      'priority': priority,
      'isCompleted': isCompleted,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (includeCreatedAt) data['createdAt'] = FieldValue.serverTimestamp();
    return data;
  }
}
