import '../entities/school_class.dart';

abstract class ClassesRepository {
  Stream<List<SchoolClass>> watchClasses();
  Future<void> createClass(String name);
    Future<void> renameClass(String id, String name);
  Future<void> deleteClass(String id);
  Future<void> setTeacherAssigned(String classId, String uid, bool assigned);
  Future<void> setStudentAssigned(String classId, String uid, bool assigned);
}