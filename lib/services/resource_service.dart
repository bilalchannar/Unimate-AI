import 'package:supabase_flutter/supabase_flutter.dart';

import 'dart:io';
import 'dart:typed_data';

import '../config/supabase_config.dart';
import 'student_store.dart';

import 'package:file_picker/file_picker.dart';

import '../models/course_model.dart';
import '../models/resource_model.dart';
import '../models/student_plan.dart';
import 'plan_service.dart';

class ResourceService {
  ResourceService({
    StudentStore? store,
    GoTrueClient? auth,
    StorageFileApi? storage,
  }) : _store = store ?? StudentStore.instance,
       _auth = auth ?? Supabase.instance.client.auth,
       _storage =
           storage ?? Supabase.instance.client.storage.from('unimate-files');

  final StudentStore _store;
  final GoTrueClient _auth;
  final StorageFileApi _storage;

  String get _uid {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Please sign in to view resources.');
    return user.id;
  }

  StudentCollection _resources() => _store.scope(_uid).collection('resources');

  Future<List<ResourceModel>> getResources() async {
    final snapshot = await _resources().orderBy('title').get();
    return snapshot.docs
        .map((doc) => ResourceModel.fromMap(doc.id, doc.data()))
        .toList();
  }

  Future<String> upload({
    required PlatformFile file,
    required CourseModel course,
    required void Function(double progress) onProgress,
  }) async {
    final fileName = file.name;
    if (!fileName.toLowerCase().endsWith('.pdf')) {
      throw StateError('Choose a PDF file.');
    }
    final fileSize = await file.length();
    if (fileSize == null || fileSize == 0) {
      throw StateError('Could not read the selected PDF.');
    }
    if (fileSize > 10 * 1024 * 1024) {
      throw StateError('PDF files must be 10 MB or smaller.');
    }
    final bytes = await file.readAsBytes();
    if (bytes.length < 5 || String.fromCharCodes(bytes.take(5)) != '%PDF-') {
      throw StateError('This file is not a readable PDF.');
    }

    if (bytes.length != fileSize) {
      throw StateError('The PDF changed. Select it again.');
    }
    final collection = _resources();
    final duplicate = await collection.firstId(
      matching: {
        'courseId': course.courseId,
        'fileName': fileName,
        'fileSize': fileSize,
      },
    );
    if (duplicate != null) {
      throw StateError(
        'A file with this name and size already exists in this course.',
      );
    }
    StudentPlan? plan;
    try {
      plan = await const PlanService().load();
    } catch (_) {
      // The storage checks the space again, so the upload can go on.
    }
    if (plan != null && !plan.hasSpaceFor(bytes.length)) {
      throw PlanLimitError(
        'Your file space is full. Delete files you no longer need or choose a bigger plan.',
      );
    }
    final doc = collection.doc();
    final storagePath = '$_uid/resources/${doc.id}/${doc.id}.pdf';
    onProgress(0);
    await _storage
        .uploadBinary(
          storagePath,
          bytes,
          fileOptions: const FileOptions(contentType: 'application/pdf'),
        )
        .timeout(SupabaseConfig.fileWait);
    final title = fileName.replaceFirst(
      RegExp(r'\.pdf$', caseSensitive: false),
      '',
    );
    final model = ResourceModel(
      resourceId: doc.id,
      courseId: course.courseId,
      courseName: course.courseName,
      title: title.isEmpty ? fileName : title,
      fileName: fileName,
      fileType: 'PDF',
      fileSize: bytes.length,
      storagePath: storagePath,
    );
    try {
      await doc.set(model.toMap());
    } catch (_) {
      try {
        await _storage.remove([storagePath]).timeout(SupabaseConfig.wait);
      } catch (_) {
        // The first error is the one that matters to the student.
      }
      rethrow;
    }
    onProgress(1);
    return doc.id;
  }

  Future<void> delete(ResourceModel resource) async {
    if (resource.storagePath.isNotEmpty) {
      await _storage
          .remove([resource.storagePath])
          .timeout(SupabaseConfig.wait);
    }
    await _resources().doc(resource.resourceId).delete();
  }

  Future<String> pdfData(ResourceModel resource) async => Uri.dataFromBytes(
    await _download(resource),
    mimeType: 'application/pdf',
  ).toString();
  Future<String> previewUrl(ResourceModel resource) => _storage
      .createSignedUrl(resource.storagePath, 300)
      .timeout(SupabaseConfig.wait);
  Future<Uint8List> _download(ResourceModel resource) =>
      _storage.download(resource.storagePath).timeout(SupabaseConfig.fileWait);

  static const _folder = 'unimate_';

  /// Removes PDFs that were opened earlier. They stay in the student's own
  /// storage. This only clears the copies on the phone.
  static Future<void> clearDownloads() async {
    try {
      await for (final item in Directory.systemTemp.list()) {
        final name = item.path.split(Platform.pathSeparator).last;
        if (item is Directory && name.startsWith(_folder)) {
          await item.delete(recursive: true);
        }
      }
    } on FileSystemException {
      // The phone clears its temporary files as well.
    }
  }

  Future<File> downloadToFile(ResourceModel resource) async {
    if (resource.storagePath.isEmpty) {
      throw StateError('This PDF is missing its storage location.');
    }
    final data = await _download(resource);
    if (data.isEmpty) {
      throw StateError('The PDF file is empty.');
    }
    final directory = await Directory.systemTemp.createTemp(_folder);
    final file = File('${directory.path}/material.pdf');
    await file.writeAsBytes(data, flush: true);
    return file;
  }
}
