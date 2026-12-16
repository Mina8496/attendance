import '../../domain/entities/school_class.dart';
import '../../domain/repositories/classes_repository.dart';
import '../datasources/classes_remote_data_source.dart';

class ClassesRepositoryImpl implements ClassesRepository {
  ClassesRepositoryImpl(this._remote);

  final ClassesRemoteDataSource _remote;

  @override
  Stream<List<SchoolClass>> watchClasses() => _remote.watchClasses();

  @override
  Future<void> createClass(String name) => _remote.createClass(name);
  @override
  Future<void> renameClass(String id, String name) =>
      _remote.renameClass(id, name);

  @override
  Future<void> deleteClass(String id) => _remote.deleteClass(id);

  @override
  Future<void> setTeacherAssigned(String classId, String uid, bool assigned) =>
      _remote.setTeacherAssigned(classId, uid, assigned);

  @override
  Future<void> setStudentAssigned(String classId, String uid, bool assigned) =>
      _remote.setStudentAssigned(classId, uid, assigned);
}
