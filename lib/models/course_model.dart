import 'package:cloud_firestore/cloud_firestore.dart';

class CourseModel {
  const CourseModel({
    required this.courseId,
    required this.courseName,
    required this.courseCode,
    required this.creditHours,
    required this.instructor,
    required this.description,
    this.syllabusUrl,
    this.syllabusFileName,
    this.progress = 0,
  });

  final String courseId;
  final String courseName;
  final String courseCode;
  final int creditHours;
  final String instructor;
  final String description;
  final String? syllabusUrl;
  final String? syllabusFileName;
  final int progress;

  factory CourseModel.fromMap(String id, Map<String, dynamic> map) {
    return CourseModel(
      courseId: id,
      courseName: map['courseName'] as String? ?? '',
      courseCode: map['courseCode'] as String? ?? '',
      creditHours: (map['creditHours'] as num?)?.toInt() ?? 0,
      instructor: map['instructor'] as String? ?? '',
      description: map['description'] as String? ?? '',
      syllabusUrl: map['syllabusUrl'] as String?,
      syllabusFileName: map['syllabusFileName'] as String?,
      progress: ((map['progress'] as num?)?.toInt() ?? 0).clamp(0, 100),
    );
  }

  Map<String, dynamic> toMap({bool includeCreatedAt = false}) {
    final data = <String, dynamic>{
      'courseId': courseId,
      'courseName': courseName.trim(),
      'courseCode': courseCode.trim().toUpperCase(),
      'creditHours': creditHours,
      'instructor': instructor.trim(),
      'description': description.trim(),
      'syllabusUrl': syllabusUrl,
      'syllabusFileName': syllabusFileName,
      'progress': progress,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (includeCreatedAt) data['createdAt'] = FieldValue.serverTimestamp();
    return data;
  }
}
