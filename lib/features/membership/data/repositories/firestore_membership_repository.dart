import 'package:attendance/core/utils/offline_writes.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../auth/domain/entities/app_user.dart';
import '../../../auth/domain/entities/user_role.dart';
import '../../../classes/domain/entities/school_class.dart';
import '../../domain/entities/join_request.dart';
import '../../domain/repositories/membership_repository.dart';

class FirestoreMembershipRepository implements MembershipRepository {
  FirestoreMembershipRepository({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _class(String classId) =>
      _db.collection('classes').doc(classId);

  // نسخة الطلب عند الفصل (الخادم والمدير يقروها)
  DocumentReference<Map<String, dynamic>> _requestAtClass(
    String classId,
    String studentId,
  ) => _class(classId).collection('joinRequests').doc(studentId);

  // نسخة الطلب عند المخدوم (عشان يشوف طلباته)
  DocumentReference<Map<String, dynamic>> _requestAtStudent(
    String classId,
    String studentId,
  ) => _db
      .collection('users')
      .doc(studentId)
      .collection('joinRequests')
      .doc(classId);

  SchoolClass _classFrom(String id, Map<String, dynamic> data) => SchoolClass(
    id: id,
    name: data['name'] as String? ?? '',
    teacherIds: (data['teacherIds'] as List<dynamic>? ?? const [])
        .cast<String>(),
    studentIds: (data['studentIds'] as List<dynamic>? ?? const [])
        .cast<String>(),
  );

  @override
  Stream<SchoolClass?> watchClass(String classId) {
    return _class(classId).snapshots().map((doc) {
      final data = doc.data();
      return data == null ? null : _classFrom(doc.id, data);
    });
  }

  @override
  Stream<List<AppUser>> watchStudents() {
    return _db
        .collection('users')
        .where('role', isEqualTo: UserRole.student.name)
        .snapshots()
        .map((snapshot) {
          final students = snapshot.docs.map((doc) {
            final data = doc.data();
            return AppUser(
              uid: doc.id,
              email: data['email'] as String?,
              displayName: data['displayName'] as String?,
              phone: data['phone'] as String?,
                            hasAccount: data['hasAccount'] as bool? ?? true,
              role: UserRole.student,
            );
          }).toList();
          students.sort(
            (a, b) => (a.displayName ?? a.email ?? '').toLowerCase().compareTo(
              (b.displayName ?? b.email ?? '').toLowerCase(),
            ),
          );
          return students;
        });
  }

    @override
  Future<void> setStudentAssigned(String classId, String uid, bool assigned) {
    return _class(classId).update({
      'studentIds': assigned
          ? FieldValue.arrayUnion([uid])
          : FieldValue.arrayRemove([uid]),
    }).queueOffline();
  }

  @override
  Future<void> approveRequest(JoinRequest request) {
    final batch = _db.batch();
    // الحساب pending بيبقى مخدوم (ولو مخدوم أصلًا مفيش تغيير).
    // approvedClassId بيثبّت للقواعد إن الخادم ده مسؤول عن الفصل اللي اتقدّم له.
    batch.update(_db.collection('users').doc(request.studentId), {
      'role': UserRole.student.name,
      'approvedClassId': request.classId,
    });
    batch.update(_class(request.classId), {
      'studentIds': FieldValue.arrayUnion([request.studentId]),
    });
    batch.delete(_requestAtClass(request.classId, request.studentId));
    batch.delete(_requestAtStudent(request.classId, request.studentId));
    return batch.commit().queueOffline();
  }

  @override
  Future<void> removeRequest(String classId, String studentId) {
    final batch = _db.batch();
    batch.delete(_requestAtClass(classId, studentId));
    batch.delete(_requestAtStudent(classId, studentId));
    return batch.commit().queueOffline();
  }

  @override
  Future<void> requestToJoin({
    required SchoolClass schoolClass,
    required AppUser student,
  }) {
    final data = {
      'classId': schoolClass.id,
      'className': schoolClass.name,
      'studentId': student.uid,
      'studentName': student.displayName ?? student.email ?? 'No name',
      'studentPhone': student.phone,
      'createdAt': FieldValue.serverTimestamp(),
    };
    final batch = _db.batch();
    batch.set(_requestAtClass(schoolClass.id, student.uid), data);
    batch.set(_requestAtStudent(schoolClass.id, student.uid), data);
    return batch.commit().queueOffline();
  }

  @override
  Stream<List<JoinRequest>> watchClassRequests(String classId) {
    return _class(classId).collection('joinRequests').snapshots().map((
      snapshot,
    ) {
      final requests = snapshot.docs.map((doc) {
        final data = doc.data();
        return JoinRequest(
          classId: classId,
          className: data['className'] as String? ?? '',
          studentId: doc.id,
          studentName: data['studentName'] as String? ?? 'No name',
          studentPhone: data['studentPhone'] as String?,
        );
      }).toList();
      requests.sort((a, b) => a.studentName.compareTo(b.studentName));
      return requests;
    });
  }


  @override
  Future<void> approveRequestAsTeacher(JoinRequest request) async {
    final studentId = request.studentId;
    final user = _db.collection('users').doc(studentId);

    // كل طلباته (ممكن يكون طلب فصلين) بنمسحها، عشان ما يفضلش له طلب
    // معلّق عند خادم تاني (لو اتوافق عليه كمخدوم هيتحوّل من خادم لمخدوم).
    final others = await user.collection('joinRequests').get();
    final classIds = {request.classId, ...others.docs.map((d) => d.id)};

    final batch = _db.batch();
    batch.update(user, {'role': UserRole.teacher.name});
    batch.update(_class(request.classId), {
      'teacherIds': FieldValue.arrayUnion([studentId]),
    });
    for (final classId in classIds) {
      batch.delete(_requestAtClass(classId, studentId));
      batch.delete(_requestAtStudent(classId, studentId));
    }
    return batch.commit();
  }

  @override
  Stream<List<SchoolClass>> watchAllClasses() {
    return _db
        .collection('classes')
        .orderBy('name')
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((d) => _classFrom(d.id, d.data())).toList(),
        );
  }

  @override
  Stream<Set<String>> watchMyRequestedClassIds(String studentId) {
    return _db
        .collection('users')
        .doc(studentId)
        .collection('joinRequests')
        .snapshots()
        .map((snapshot) => snapshot.docs.map((d) => d.id).toSet());
  }
}