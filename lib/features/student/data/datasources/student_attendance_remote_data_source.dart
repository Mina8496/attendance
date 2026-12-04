import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../attendance/domain/entities/attendance_status.dart';
import '../../domain/entities/student_attendance_record.dart';

abstract class StudentAttendanceRemoteDataSource {
  Stream<List<StudentAttendanceRecord>> watchRecords(String studentId);
}

class FirestoreStudentAttendanceRemoteDataSource
    implements StudentAttendanceRemoteDataSource {
  FirestoreStudentAttendanceRemoteDataSource({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  @override
  Stream<List<StudentAttendanceRecord>> watchRecords(String studentId) {
    return _db
        .collection('users')
        .doc(studentId)
        .collection('attendance')
        .orderBy('date', descending: true)
        .snapshots()
        .map(
          (snapshot) => [
            for (final doc in snapshot.docs)
              if (AttendanceStatus.fromString(doc.data()['status'] as String?)
                  case final status?)
                StudentAttendanceRecord(
                  classId: doc.data()['classId'] as String? ?? '',
                  className: doc.data()['className'] as String? ?? '',
                  date: doc.data()['date'] as String? ?? '',
                  status: status,
                ),
          ],
        );
  }
}