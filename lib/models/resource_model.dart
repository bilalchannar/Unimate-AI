import 'package:cloud_firestore/cloud_firestore.dart';

class ResourceModel {
  const ResourceModel({
    required this.resourceId,
    required this.courseId,
    required this.courseName,
    required this.title,
    required this.fileName,
    required this.fileType,
    required this.fileSize,
    required this.storagePath,
    this.pageCount,
    this.uploadedAt,
  });

  final String resourceId;
  final String courseId;
  final String courseName;
  final String title;
  final String fileName;
  final String fileType;
  final int fileSize;
  final String storagePath;
  final int? pageCount;
  final DateTime? uploadedAt;

  factory ResourceModel.fromMap(String id, Map<String, dynamic> map) {
    final time = map['uploadedAt'];
    return ResourceModel(
      resourceId: id,
      courseId: map['courseId'] as String? ?? '',
      courseName: map['courseName'] as String? ?? '',
      title: map['title'] as String? ?? '',
      fileName: map['fileName'] as String? ?? '',
      fileType: map['fileType'] as String? ?? 'PDF',
      fileSize: (map['fileSize'] as num?)?.toInt() ?? 0,
      storagePath: map['storagePath'] as String? ?? '',
      pageCount: (map['pageCount'] as num?)?.toInt(),
      uploadedAt: time is Timestamp ? time.toDate() : null,
    );
  }

  Map<String, dynamic> toMap() => {
    'resourceId': resourceId,
    'courseId': courseId,
    'courseName': courseName,
    'title': title,
    'fileName': fileName,
    'fileType': fileType,
    'fileSize': fileSize,
    'storagePath': storagePath,
    'pageCount': pageCount,
    'uploadedAt': FieldValue.serverTimestamp(),
    'updatedAt': FieldValue.serverTimestamp(),
  };
}
