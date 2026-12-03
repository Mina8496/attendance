import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/school_class.dart';

abstract class ClassesRemoteDataSource {
  Stream<List<SchoolClass>> watchClasses();
  Future<void> createClass(String name);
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
    return _col.orderBy('name').snapshots().map(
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

  @override
  Future<void> createClass(String name) {
    return _col.add({
      'name': name,
      'teacherIds': <String>[],
      'studentIds': <String>[],
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> deleteClass(String id) => _col.doc(id).delete();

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
    });
  }
}