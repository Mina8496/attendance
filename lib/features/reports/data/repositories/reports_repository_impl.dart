import '../../../attendance/domain/entities/attendance_sheet.dart';
import '../../domain/repositories/reports_repository.dart';
import '../datasources/reports_remote_data_source.dart';

class ReportsRepositoryImpl implements ReportsRepository {
  ReportsRepositoryImpl(this._remote);

  final ReportsRemoteDataSource _remote;

  @override
  Future<List<AttendanceSheet>> getSheets(
    String classId,
    String from,
    String to,
  ) => _remote.getSheets(classId, from, to);
}