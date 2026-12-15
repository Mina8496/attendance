import 'dart:async';
import 'dart:developer' as developer;

/// عدّاد التعديلات اللي اتحفظت على الجهاز ولسه السيرفر ما أكّدهاش
/// (بيحصل لما مفيش نت). بيقل لوحده لما السيرفر يرد.
abstract class SyncTracker {
  static int queuedWrites = 0;
}

extension QueueOffline on Future<void> {
  /// Firestore بيحفظ الكتابة على الجهاز فورًا ويبعتها للسيرفر لما النت يرجع،
  /// بس الـ Future بتاعها ما بتخلصش غير لما السيرفر يرد، فلو مفيش نت الشاشة
  /// كانت هتفضل مستنية. هنا بنستنى ثواني معدودة: لو السيرفر رد (أو رفض)
  /// بنكمّل عادي (والرفض بيظهر كخطأ)، ولو معداش الوقت نعتبرها
  /// "اتحفظت على الجهاز" ونكمّل.
  Future<void> queueOffline({
    Duration wait = const Duration(seconds: 3),
  }) async {
    try {
      await timeout(wait);
    } on TimeoutException {
      SyncTracker.queuedWrites++;
      developer.log('Write queued offline; it will sync automatically.');
      unawaited(
        then<void>((_) {}, onError: (Object _) {}).whenComplete(
          () => SyncTracker.queuedWrites--,
        ),
      );
    }
  }
}