import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/attendance_model.dart';
import '../models/planner_task_model.dart';

class PlannerService {
  PlannerService({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  String get _uid {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Please sign in first.');
    return user.uid;
  }

  CollectionReference<Map<String, dynamic>> get _tasks =>
      _firestore.collection('students').doc(_uid).collection('planner_tasks');
  CollectionReference<Map<String, dynamic>> get _attendance =>
      _firestore.collection('students').doc(_uid).collection('attendance');

  Future<List<PlannerTaskModel>> getTasks() async {
    final result = await _tasks.get();
    return result.docs
        .map((doc) => PlannerTaskModel.fromMap(doc.id, doc.data()))
        .toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
  }

  Future<void> saveTask(PlannerTaskModel task, {String? existingId}) async {
    final reference = existingId == null
        ? _tasks.doc()
        : _tasks.doc(existingId);
    final data = task.toMap(includeCreatedAt: existingId == null);
    data['taskId'] = reference.id;
    await reference.set(data, SetOptions(merge: true));
  }

  Future<void> deleteTask(String taskId) => _tasks.doc(taskId).delete();

  Future<AttendanceModel?> getAttendance(String courseId) async {
    final result = await _attendance.doc(courseId).get();
    if (!result.exists || result.data() == null) return null;
    return AttendanceModel.fromMap(result.data()!);
  }

  Future<List<AttendanceModel>> getAttendanceRecords() async {
    final snapshot = await _attendance.get();
    return snapshot.docs
        .map((doc) => AttendanceModel.fromMap(doc.data()))
        .toList();
  }

  Future<void> saveAttendance(AttendanceModel record) => _attendance
      .doc(record.courseId)
      .set(record.toMap(), SetOptions(merge: true));
}
