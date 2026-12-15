import 'package:attendance/core/utils/offline_writes.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../auth/domain/entities/app_user.dart';
import '../../../auth/domain/entities/user_role.dart';
import '../../../classes/domain/entities/school_class.dart';
import '../../domain/entities/attendance_sheet.dart';
import '../../domain/entities/attendance_status.dart';

abstract class AttendanceRemoteDataSource {
  Stream<List<SchoolClass>> watchTeacherClasses(String teacherId);
  Future<List<AppUser>> getStudents(List<String> studentIds);
  Future<AttendanceSheet?> getSheet(String classId, String date);
  Future<void> saveSheet(AttendanceSheet sheet);
}

class FirestoreAttendanceRemoteDataSource
    implements AttendanceRemoteDataSource {
  FirestoreAttendanceRemoteDataSource({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  @override
  Stream<List<SchoolClass>> watchTeacherClasses(String teacherId) {
    // من غير orderBy عشان ما نحتاجش index، والترتيب بيتم هنا
    return _db
        .collection('classes')
        .where('teacherIds', arrayContains: teacherId)
        .snapshots()
        .map((snapshot) {
          final classes = snapshot.docs.map((doc) {
            final data = doc.data();
            return SchoolClass(
              id: doc.id,
              name: data['name'] as String? ?? '',
              teacherIds: (data['teacherIds'] as List<dynamic>? ?? const [])
                  .cast<String>(),
              studentIds: (data['studentIds'] as List<dynamic>? ?? const [])
                  .cast<String>(),
            );
          }).toList();
          classes.sort((a, b) => a.name.compareTo(b.name));
          return classes;
        });
  }

  @override
  Future<List<AppUser>> getStudents(List<String> studentIds) async {
    if (studentIds.isEmpty) return [];
    final ids = studentIds.toSet();

    // الخادم مسموح له يقرأ المستخدمين اللي دورهم student بس (من القواعد)،
    // فبنجيبهم كلهم وبنفلتر على مخدومين الفصل.
    // بدون نت بيرجع من النسخة المحفوظة على الجهاز.
    final snapshot = await _db
        .collection('users')
        .where('role', isEqualTo: UserRole.student.name)
        .get();

    final students = snapshot.docs.where((doc) => ids.contains(doc.id)).map((
      doc,
    ) {
      final data = doc.data();
      return AppUser(
        uid: doc.id,
        email: data['email'] as String?,
        displayName: data['displayName'] as String?,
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
  }

  @override
  Future<AttendanceSheet?> getSheet(String classId, String date) async {
    final ref = _db.collection('attendance').doc('${classId}_$date');
    DocumentSnapshot<Map<String, dynamic>>? doc;
    try {
      doc = await ref.get();
    } on FirebaseException catch (error) {
      // مفيش نت ومفيش نسخة محفوظة من اليوم ده: نعتبره "لسه ما اتسجّلش"
      if (error.code != 'unavailable') rethrow;
    }
    final data = doc?.data();
    if (data == null) return null;
    return attendanceSheetFromMap(data);
  }

  @override
  Future<void> saveSheet(AttendanceSheet sheet) {
    final batch = _db.batch();

    // المستند الأصلي (للخادم والمدير والتقارير)
    batch.set(_db.collection('attendance').doc(sheet.id), {
      'classId': sheet.classId,
      'date': sheet.date,
      'takenBy': sheet.takenBy,
      'records': {
        for (final entry in sheet.records.entries) entry.key: entry.value.name,
      },
      'updatedAt': FieldValue.serverTimestamp(),
    });

    // نسخة لكل مخدوم عشان يشوف حضوره هو بس
    for (final entry in sheet.records.entries) {
      batch.set(
        _db
            .collection('users')
            .doc(entry.key)
            .collection('attendance')
            .doc(sheet.id),
        {
          'classId': sheet.classId,
          'className': sheet.className,
          'date': sheet.date,
          'status': entry.value.name,
          'takenBy': sheet.takenBy,
          'updatedAt': FieldValue.serverTimestamp(),
        },
      );
    }

    // بدون نت: بيتحفظ على الجهاز ويتبعت لوحده لما النت يرجع
    return batch.commit().queueOffline();
  }
}

/// بيحوّل مستند attendance لـ AttendanceSheet (بيستخدمها التقارير كمان)
AttendanceSheet attendanceSheetFromMap(Map<String, dynamic> data) {
  final raw = data['records'] as Map<String, dynamic>? ?? const {};
  return AttendanceSheet(
    classId: data['classId'] as String? ?? '',
    date: data['date'] as String? ?? '',
    takenBy: data['takenBy'] as String? ?? '',
    records: {
      for (final entry in raw.entries)
        entry.key: ?AttendanceStatus.fromString(entry.value as String?),
    },
  );
}