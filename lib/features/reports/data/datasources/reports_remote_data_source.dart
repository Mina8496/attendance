import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../attendance/data/datasources/attendance_remote_data_source.dart';
import '../../../attendance/domain/entities/attendance_sheet.dart';

abstract class ReportsRemoteDataSource {
  Future<List<AttendanceSheet>> getSheets(
    String classId,
    String from,
    String to,
  );
}

class FirestoreReportsRemoteDataSource implements ReportsRemoteDataSource {
  FirestoreReportsRemoteDataSource({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  @override
  Future<List<AttendanceSheet>> getSheets(
    String classId,
    String from,
    String to,
  ) async {
    // اسم المستند classId_التاريخ، فبنستخدمه كمدى (من غير Index جديد)
    final snapshot = await _db
        .collection('attendance')
        .where(
          FieldPath.documentId,
          isGreaterThanOrEqualTo: '${classId}_$from',
        )
        .where(FieldPath.documentId, isLessThanOrEqualTo: '${classId}_$to')
        .get();

    return snapshot.docs.map((doc) => attendanceSheetFromMap(doc.data())).toList();
  }
}