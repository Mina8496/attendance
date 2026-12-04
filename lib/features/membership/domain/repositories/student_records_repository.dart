import '../../../auth/domain/entities/app_user.dart';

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

  /// حسابات حقيقية (مخدوم أو pending) تنفع تتربط بمخدوم من غير حساب.
  Future<List<AppUser>> getLinkCandidates();

  /// يدمج سجل المخدوم من غير حساب في الحساب الحقيقي ثم يمسح السجل القديم.
  Future<void> linkToAccount({
    required String recordId,
    required String accountUid,
  });

  /// يجيب بيانات مستخدم واحد (لتعديل بياناتي أنا).
  Future<AppUser?> getUser(String id);
}
