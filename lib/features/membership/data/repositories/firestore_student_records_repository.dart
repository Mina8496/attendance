import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../auth/domain/entities/app_user.dart';
import '../../../auth/domain/entities/user_role.dart';
import '../../domain/repositories/student_records_repository.dart';

class FirestoreStudentRecordsRepository implements StudentRecordsRepository {
  FirestoreStudentRecordsRepository({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  @override
  Future<void> addStudent({
    required String name,
    String? phone,
    String? classId,
  }) {
    final ref = _db.collection('users').doc(); // id تلقائي
    final batch = _db.batch();
    batch.set(ref, {
      'displayName': name,
      'phone': phone,
      'role': UserRole.student.name,
      'hasAccount': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
    if (classId != null) {
      batch.update(_db.collection('classes').doc(classId), {
        'studentIds': FieldValue.arrayUnion([ref.id]),
      });
    }
    return batch.commit();
  }

  @override
  Future<void> updateStudent({
    required String id,
    required String name,
    String? phone,
  }) {
    return _db.collection('users').doc(id).update({
      'displayName': name,
      'phone': phone,
    });
  }

    @override
  Future<AppUser?> getUser(String id) async {
    final doc = await _db.collection('users').doc(id).get();
    final data = doc.data();
    if (data == null) return null;
    return AppUser(
      uid: doc.id,
      email: data['email'] as String?,
      displayName: data['displayName'] as String?,
      phone: data['phone'] as String?,
      role: UserRole.fromString(data['role'] as String?),
      hasAccount: data['hasAccount'] as bool? ?? true,
    );
  }

  @override
  Future<List<AppUser>> getLinkCandidates() async {
    final snapshot = await _db
        .collection('users')
        .where(
          'role',
          whereIn: [UserRole.student.name, UserRole.pending.name],
        )
        .get();

    final accounts = snapshot.docs
        .where((doc) => doc.data()['hasAccount'] as bool? ?? true)
        .map((doc) {
          final data = doc.data();
          return AppUser(
            uid: doc.id,
            email: data['email'] as String?,
            displayName: data['displayName'] as String?,
            phone: data['phone'] as String?,
            role: UserRole.fromString(data['role'] as String?),
          );
        })
        .toList();
    return accounts;
  }

  @override
  Future<void> linkToAccount({
    required String recordId,
    required String accountUid,
  }) async {
    final users = _db.collection('users');

    final accountSnap = await users.doc(accountUid).get();
    if (!accountSnap.exists) throw StateError('Account not found');
    final accountRole = UserRole.fromString(
      accountSnap.data()?['role'] as String?,
    );

    // كل الفصول اللي فيها السجل القديم
    final classes = await _db
        .collection('classes')
        .where('studentIds', arrayContains: recordId)
        .get();
    // كل مستندات الحضور اللي فيها السجل القديم (حتى لو اتشال من الفصل بعدين)
    final sheets = await _db
        .collection('attendance')
        .where('records.$recordId', whereIn: ['present', 'absent', 'late'])
        .get();
    // نسخ الحضور الخاصة بالسجل القديم
    final oldCopies = await users.doc(recordId).collection('attendance').get();

    // المرحلة 1: نضيف الحساب الحقيقي (لو اتعادت مفيش مشكلة)
    final addOps = <void Function(WriteBatch)>[];
    if (accountRole == UserRole.pending) {
      addOps.add(
        (b) => b.update(users.doc(accountUid), {'role': UserRole.student.name}),
      );
    }
    for (final c in classes.docs) {
      addOps.add(
        (b) => b.update(c.reference, {
          'studentIds': FieldValue.arrayUnion([accountUid]),
        }),
      );
    }
    for (final s in sheets.docs) {
      final records = s.data()['records'] as Map<String, dynamic>;
      addOps.add(
        (b) => b.update(s.reference, {'records.$accountUid': records[recordId]}),
      );
    }
    for (final copy in oldCopies.docs) {
      addOps.add(
        (b) => b.set(
          users.doc(accountUid).collection('attendance').doc(copy.id),
          copy.data(),
        ),
      );
    }

    // المرحلة 2: نمسح القديم (بعد ما الجديد اتكتب بنجاح)
    final removeOps = <void Function(WriteBatch)>[];
    for (final c in classes.docs) {
      removeOps.add(
        (b) => b.update(c.reference, {
          'studentIds': FieldValue.arrayRemove([recordId]),
        }),
      );
    }
    for (final s in sheets.docs) {
      removeOps.add(
        (b) => b.update(s.reference, {'records.$recordId': FieldValue.delete()}),
      );
    }
    for (final copy in oldCopies.docs) {
      removeOps.add((b) => b.delete(copy.reference));
    }
    removeOps.add((b) => b.delete(users.doc(recordId)));

    await _commitAll(addOps);
    await _commitAll(removeOps);
  }

  /// الـ batch حده 500 عملية، فبنقسم على دفعات 400.
  Future<void> _commitAll(List<void Function(WriteBatch)> ops) async {
    const chunkSize = 400;
    for (var i = 0; i < ops.length; i += chunkSize) {
      final batch = _db.batch();
      for (final op in ops.skip(i).take(chunkSize)) {
        op(batch);
      }
      await batch.commit();
    }
  }
}