import '../../../auth/domain/entities/app_user.dart';
import '../../../classes/domain/entities/school_class.dart';
import '../../domain/entities/attendance_sheet.dart';
import '../../domain/repositories/attendance_repository.dart';
import '../datasources/attendance_remote_data_source.dart';

class AttendanceRepositoryImpl implements AttendanceRepository {
  AttendanceRepositoryImpl(this._remote);

  final AttendanceRemoteDataSource _remote;

  @override
  Stream<List<SchoolClass>> watchTeacherClasses(String teacherId) =>
      _remote.watchTeacherClasses(teacherId);

  @override
  Future<List<AppUser>> getStudents(List<String> studentIds) =>
      _remote.getStudents(studentIds);

  @override
  Future<AttendanceSheet?> getSheet(String classId, String date) =>
      _remote.getSheet(classId, date);

  @override
  Future<void> saveSheet(AttendanceSheet sheet) => _remote.saveSheet(sheet);
}