import '../../../auth/domain/entities/app_user.dart';
import '../entities/link_request.dart';

/// مخدومين من غير حساب: إضافة، تعديل، وربطهم بحساب حقيقي.
abstract class StudentRecordsRepository {
  /// يضيف مخدوم من غير حساب، ولو classId موجود يضيفه للفصل في نفس العملية.
  Future<void> addStudent({
    required String name,
    String? phone,
    String? classId,
  });

  Future<void> updateStudent({
    required String id,
    required String name,
    String? phone,
  });

  /// يجيب بيانات مستخدم واحد (لتعديل بياناتي أنا).
  Future<AppUser?> getUser(String id);

  /// حسابات حقيقية (مخدوم أو pending) تنفع تتربط بمخدوم من غير حساب (للمدير).
  Future<List<AppUser>> getLinkCandidates();

  /// يدمج سجل المخدوم من غير حساب في الحساب الحقيقي ثم يمسح السجل القديم (للمدير).
  Future<void> linkToAccount({
    required String recordId,
    required String accountUid,
  });

  // ---- طلبات الربط (الخادم يطلب، والمدير يوافق) ----
  Stream<List<LinkRequest>> watchLinkRequests(String classId);

  Future<void> requestLink({
    required String classId,
    required AppUser record,
    required AppUser account,
  });

  /// للمدير: ينفّذ الدمج ثم يمسح الطلب
  Future<void> approveLinkRequest(LinkRequest request);

  /// رفض من المدير، أو إلغاء من الخادم
  Future<void> rejectLinkRequest(LinkRequest request);
}