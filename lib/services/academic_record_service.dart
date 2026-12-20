import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AcademicRecordService {
  AcademicRecordService({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  DocumentReference<Map<String, dynamic>> get _record {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw StateError('Please sign in first.');
    return _firestore
        .collection('students')
        .doc(uid)
        .collection('academic_records')
        .doc('current');
  }

  Future<Map<String, dynamic>> load() async {
    final snapshot = await _record.get();
    return snapshot.data() ?? <String, dynamic>{};
  }

  Future<void> save(Map<String, dynamic> values) async {
    await _record.set({
      ...values,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(mergeFields: [...values.keys, "updatedAt"]));
  }
}
