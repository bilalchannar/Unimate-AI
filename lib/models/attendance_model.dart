import 'package:cloud_firestore/cloud_firestore.dart';

class AttendanceModel {
  const AttendanceModel({
    required this.courseId,
    required this.courseName,
    required this.courseCode,
    required this.classesHeld,
    required this.classesAttended,
    required this.requiredPercentage,
  });

  final String courseId;
  final String courseName;
  final String courseCode;
  final int classesHeld;
  final int classesAttended;
  final int requiredPercentage;

  factory AttendanceModel.fromMap(Map<String, dynamic> map) => AttendanceModel(
    courseId: map['courseId'] as String? ?? '',
    courseName: map['courseName'] as String? ?? '',
    courseCode: map['courseCode'] as String? ?? '',
    classesHeld: (map['classesHeld'] as num?)?.toInt() ?? 0,
    classesAttended: (map['classesAttended'] as num?)?.toInt() ?? 0,
    requiredPercentage: (map['requiredPercentage'] as num?)?.toInt() ?? 75,
  );

  Map<String, dynamic> toMap() => {
    'attendanceId': courseId,
    'courseId': courseId,
    'courseName': courseName,
    'courseCode': courseCode,
    'classesHeld': classesHeld,
    'classesAttended': classesAttended,
    'requiredPercentage': requiredPercentage,
    'updatedAt': FieldValue.serverTimestamp(),
  };
}

class AttendanceCalculations {
  const AttendanceCalculations({
    required this.current,
    required this.classesToRecover,
    required this.allowedAbsences,
  });
  final double current;
  final int classesToRecover;
  final int allowedAbsences;

  factory AttendanceCalculations.calculate({
    required int held,
    required int attended,
    required int requiredPercent,
  }) {
    final current = held == 0 ? 0.0 : attended / held * 100;
    if (held < 0 ||
        attended < 0 ||
        attended > held ||
        requiredPercent < 1 ||
        requiredPercent > 100) {
      return const AttendanceCalculations(
        current: 0,
        classesToRecover: 0,
        allowedAbsences: 0,
      );
    }
    final gap = held * requiredPercent - attended * 100;
    // -1 means past absences make perfect attendance unattainable.
    final recover = gap <= 0
        ? 0
        : requiredPercent == 100
        ? -1
        : (gap + 99 - requiredPercent) ~/ (100 - requiredPercent);
    final absences = gap >= 0 ? 0 : (-gap) ~/ requiredPercent;
    return AttendanceCalculations(
      current: current,
      classesToRecover: recover,
      allowedAbsences: absences,
    );
  }
}
