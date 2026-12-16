import 'package:attendance/core/utils/offline_writes.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/school_class.dart';

abstract class ClassesRemoteDataSource {
  Stream<List<SchoolClass>> watchClasses();
  Future<void> createClass(String name);
  Future<void> renameClass(String id, String name);
  Future<void> deleteClass(String id);
  Future<void> setTeacherAssigned(String classId, String uid, bool assigned);
  Future<void> setStudentAssigned(String classId, String uid, bool assigned);
}

class FirestoreClassesRemoteDataSource implements ClassesRemoteDataSource {
  FirestoreClassesRemoteDataSource({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('classes');

  @override
  Stream<List<SchoolClass>> watchClasses() {
    return _col
        .orderBy('name')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs.map((doc) {
            final data = doc.data();
            return SchoolClass(
              id: doc.id,
              name: data['name'] as String? ?? '',
              teacherIds: (data['teacherIds'] as List<dynamic>? ?? const [])
                  .cast<String>(),
              studentIds: (data['studentIds'] as List<dynamic>? ?? const [])
                  .cast<String>(),
            );
          }).toList(),
        );
  }

  // كل الكتابات تحت بتستخدم queueOffline(): بدون نت بتتحفظ على الجهاز
  // وتتبعت لوحدها لما النت يرجع، والشاشة ما بتستناش السيرفر أكتر من 3 ثواني.

  @override
  Future<void> createClass(String name) {
    // doc().set بدل add() عشان الـ Future ترجع Future<void> وتناسب queueOffline
    return _col.doc().set({
      'name': name,
      'teacherIds': <String>[],
      'studentIds': <String>[],
      'createdAt': FieldValue.serverTimestamp(),
    }).queueOffline();
  }

  @override
  Future<void> renameClass(String id, String name) =>
      _col.doc(id).update({'name': name}).queueOffline();

  @override
  Future<void> deleteClass(String id) => _col.doc(id).delete().queueOffline();

  @override
  Future<void> setTeacherAssigned(String classId, String uid, bool assigned) =>
      _setMember(classId, 'teacherIds', uid, assigned);

  @override
  Future<void> setStudentAssigned(String classId, String uid, bool assigned) =>
      _setMember(classId, 'studentIds', uid, assigned);

  Future<void> _setMember(
    String classId,
    String field,
    String uid,
    bool assigned,
  ) {
    return _col.doc(classId).update({
      field: assigned
          ? FieldValue.arrayUnion([uid])
          : FieldValue.arrayRemove([uid]),
    }).queueOffline();
  }
}
