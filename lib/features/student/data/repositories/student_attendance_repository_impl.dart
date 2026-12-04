import '../../domain/entities/student_attendance_record.dart';
import '../../domain/repositories/student_attendance_repository.dart';
import '../datasources/student_attendance_remote_data_source.dart';

class StudentAttendanceRepositoryImpl implements StudentAttendanceRepository {
  StudentAttendanceRepositoryImpl(this._remote);

  final StudentAttendanceRemoteDataSource _remote;

  @override
  Stream<List<StudentAttendanceRecord>> watchRecords(String studentId) =>
      _remote.watchRecords(studentId);
}