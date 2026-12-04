import '../../../auth/domain/entities/app_user.dart';
import '../../../classes/domain/entities/school_class.dart';
import '../entities/join_request.dart';

abstract class MembershipRepository {
  // ---- للخادم والمدير: مخدومين الفصل ----
  Stream<SchoolClass?> watchClass(String classId);
  Stream<List<AppUser>> watchStudents();
  Future<void> setStudentAssigned(String classId, String uid, bool assigned);

  // ---- للخادم والمدير: طلبات الانضمام ----
  Stream<List<JoinRequest>> watchClassRequests(String classId);
  Future<void> approveRequest(JoinRequest request);

  /// بيمسح الطلب (رفض من الخادم/المدير، أو إلغاء من المخدوم)
  Future<void> removeRequest(String classId, String studentId);

  // ---- للمخدوم ----
  Stream<List<SchoolClass>> watchAllClasses();
  Stream<Set<String>> watchMyRequestedClassIds(String studentId);
  Future<void> requestToJoin({
    required SchoolClass schoolClass,
    required AppUser student,
  });
}