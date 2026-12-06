/// طلب ربط: الخادم عايز يدمج سجل مخدوم من غير حساب في حساب حقيقي (والمدير يوافق).
class LinkRequest {
  const LinkRequest({
    required this.classId,
    required this.recordId,
    required this.recordName,
    required this.accountUid,
    required this.accountName,
  });

  final String classId;

  /// المخدوم من غير حساب
  final String recordId;
  final String recordName;

  /// الحساب الحقيقي
  final String accountUid;
  final String accountName;
}