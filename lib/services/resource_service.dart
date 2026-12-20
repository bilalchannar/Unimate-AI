import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:file_picker/file_picker.dart';

import '../models/course_model.dart';
import '../models/resource_model.dart';

class ResourceService {
  ResourceService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    FirebaseStorage? storage,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _auth = auth ?? FirebaseAuth.instance,
       _storage = storage ?? FirebaseStorage.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final FirebaseStorage _storage;

  String get _uid {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Please sign in to view resources.');
    return user.uid;
  }

  CollectionReference<Map<String, dynamic>> _resources() =>
      _firestore.collection('students').doc(_uid).collection('resources');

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
    final matches = await collection
        .where('courseId', isEqualTo: course.courseId)
        .get();
    if (matches.docs.any(
      (d) =>
          d.data()['fileName'] == fileName && d.data()['fileSize'] == fileSize,
    )) {
      throw StateError(
        'A file with this name and size already exists in this course.',
      );
    }
    final doc = collection.doc();
    final storagePath = 'students/$_uid/resources/${doc.id}/${doc.id}.pdf';
    final reference = _storage.ref(storagePath);
    final task = reference.putData(
      bytes,
      SettableMetadata(contentType: 'application/pdf'),
    );
    final listener = task.snapshotEvents.listen(
      (snapshot) {
        if (snapshot.totalBytes > 0) {
          onProgress(snapshot.bytesTransferred / snapshot.totalBytes);
        }
      },
      onError: (Object error) {
        /* Awaiting task reports the upload error. */
      },
    );
    try {
      await task;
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
        await reference.delete();
        rethrow;
      }
      return doc.id;
    } finally {
      await listener.cancel();
    }
  }

  Future<void> delete(ResourceModel resource) async {
    if (resource.storagePath.isNotEmpty) {
      try {
        await _storage.ref(resource.storagePath).delete();
      } on FirebaseException catch (error) {
        if (error.code != 'object-not-found') {
          rethrow;
        }
      }
    }
    await _resources().doc(resource.resourceId).delete();
  }

  Future<File> downloadToFile(ResourceModel resource) async {
    if (resource.storagePath.isEmpty) {
      throw StateError('This PDF is missing its storage location.');
    }
    final data = await _storage
        .ref(resource.storagePath)
        .getData(10 * 1024 * 1024);
    if (data == null || data.isEmpty) {
      throw StateError('The PDF file is empty.');
    }
    final directory = await Directory.systemTemp.createTemp('unimate_');
    final file = File('${directory.path}/material.pdf');
    await file.writeAsBytes(data, flush: true);
    return file;
  }
}
