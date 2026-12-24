import 'package:unimate_ai/services/planner_service.dart';
import 'package:unimate_ai/services/student_store.dart';
import 'package:unimate_ai/models/planner_task_model.dart';
import 'package:unimate_ai/models/attendance_model.dart';

import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart' show XFile;
import 'package:unimate_ai/config/supabase_config.dart';
import 'package:unimate_ai/services/account_service.dart';
import 'package:unimate_ai/services/course_service.dart';
import 'package:unimate_ai/services/resource_service.dart';
import 'package:unimate_ai/models/course_model.dart';

final class Pdf extends PlatformFile {
  @override
  String get name => 'UniMateQA.pdf';
  final bytes = Uint8List.fromList(utf8.encode('%PDF-1.4\n%%EOF'));
  @override
  Future<int> length() async => bytes.length;
  @override
  Future<Uint8List> readAsBytes() async => bytes;
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'Live Supabase student and file isolation',
    () async {
      HttpOverrides.global = null;
      SharedPreferences.setMockInitialValues({});
      await SupabaseConfig.initialize();
      final account = AccountService();
      final users = jsonDecode(
        File(Platform.environment['UNIMATE_QA']!).readAsStringSync(),
      );
      final client = Supabase.instance.client;
      Future<void> login(int i) async {
        await account.signIn(users[i]['email'], users[i]['password']);
      }

      await login(0);
      final id = account.currentUser!.id;
      final student = (await account.getStudentProfile(id))!;
      expect(student.fullName, 'UniMate QA');
      await account.saveAcademicProfile(
        student.copyWith(university: 'QA University'),
      );
      final dir = await Directory.systemTemp.createTemp();
      final photo = File('${dir.path}/picture.png');
      await photo.writeAsBytes(
        base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
        ),
      );
      await account.uploadProfilePhoto(XFile(photo.path));
      final updated = (await account.getStudentProfile(id))!;
      expect(updated.university, 'QA University');
      expect(updated.profilePhotoUrl, startsWith('https://'));
      await photo.delete();
      await dir.delete();
      final courses = CourseService();
      final code = 'QA${DateTime.now().millisecondsSinceEpoch}';
      final cid = await courses.saveCourse(
        CourseModel(
          courseId: '',
          courseName: 'Test',
          courseCode: code,
          creditHours: 3,
          instructor: 'QA',
          description: 'Test',
        ),
      );
      final course = (await courses.getCourse(cid))!;
      final planner = PlannerService();
      final due = DateTime(2027, 3, 2, 10);
      await planner.saveTask(
        PlannerTaskModel(
          taskId: '',
          title: 'QA',
          description: '',
          taskType: 'Class',
          courseId: cid,
          courseName: 'Test',
          courseCode: code,
          dueDate: due,
          dueTime: '10:00',
          priority: 'High',
        ),
      );
      final task = (await planner.getTasks()).firstWhere(
        (t) => t.courseId == cid,
      );
      expect(task.dueDate, due);
      await planner.deleteTask(task.taskId);
      await planner.saveAttendance(
        AttendanceModel(
          courseId: cid,
          courseName: 'Test',
          courseCode: code,
          classesHeld: 24,
          classesAttended: 17,
          requiredPercentage: 75,
        ),
      );
      expect((await planner.getAttendance(cid))?.classesAttended, 17);
      for (final kind in [
        'academic_records',
        'quizzes',
        'quiz_attempts',
        'study_plans',
        'saved_notes',
        'saved_summaries',
      ]) {
        final doc = StudentStore.instance.collection(kind).doc();
        await doc.set({
          'items': [
            {'date': due},
          ],
        });
        expect((await doc.get()).data()!['items'][0]['date'], due);
        await doc.delete();
      }
      final files = ResourceService();
      final pdf = Pdf();
      final rid = await files.upload(
        file: pdf,
        course: course,
        onProgress: (_) {},
      );
      final resource = (await files.getResources()).firstWhere(
        (r) => r.resourceId == rid,
      );
      final copy = await files.downloadToFile(resource);
      expect(await copy.readAsBytes(), pdf.bytes);
      await copy.delete();
      await copy.parent.delete();
      await expectLater(
        files.upload(file: pdf, course: course, onProgress: (_) {}),
        throwsStateError,
      );
      await client.auth.signOut();
      await login(1);
      expect(await courses.getCourse(cid), isNull);
      await expectLater(
        client.rpc(
          'merge_student_record',
          params: {
            'student': id,
            'category': 'courses',
            'identifier': cid,
            'changes': {'courseName': 'forbidden'},
          },
        ),
        throwsA(isA<PostgrestException>()),
      );
      await expectLater(
        files.downloadToFile(resource),
        throwsA(isA<StorageException>()),
      );
      await client.auth.signOut();
      await login(0);
      await files.delete(resource);
      await courses.deleteCourse(cid);
      expect(await planner.getAttendance(cid), isNull);
      await StudentStore.instance.collection('students').doc(id).set({
        'photoPath': null,
      }, merge: true);
      await client.storage.from('unimate-files').remove([
        '$id/profile/avatar.png',
      ]);
      await client.auth.signOut();
      await Supabase.instance.dispose();
    },
    skip: Platform.environment['UNIMATE_QA'] == null,
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
