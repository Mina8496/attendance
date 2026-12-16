import 'package:attendance/core/utils/offline_writes.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/app_user.dart';
import '../../domain/entities/user_role.dart';

typedef UserProfile = ({
  UserRole role,
  String? displayName,
  String? phone,
  bool suspended,
});

abstract class UsersRemoteDataSource {
  Future<void> createProfile({
    required String uid,
    required String email,
    String? displayName,
    String? phone,
  });

  /// يعمل المستند لو مش موجود (بدور pending)، ولو موجود ما بيعملش حاجة.
  Future<void> ensureProfile({
    required String uid,
    required String email,
    String? displayName,
    String? phone,
  });

  Stream<UserProfile> watchProfile(String uid);

  /// للمدير: كل المستخدمين.
  Stream<List<AppUser>> watchAllUsers();

  /// للمدير: تغيير دور مستخدم.
  Future<void> updateRole(String uid, UserRole role);

  /// للمدير: إيقاف حساب أو إرجاعه.
  Future<void> setSuspended(String uid, bool suspended);
}

class FirestoreUsersRemoteDataSource implements UsersRemoteDataSource {
  FirestoreUsersRemoteDataSource({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _doc(String uid) =>
      _db.collection('users').doc(uid);

  @override
  Future<void> createProfile({
    required String uid,
    required String email,
    String? displayName,
    String? phone,
  }) {
    return _doc(uid).set({
      'email': email,
      'displayName': displayName,
      'phone': phone,
      'role': UserRole.pending.name, // دايمًا pending عند التسجيل
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> ensureProfile({
    required String uid,
    required String email,
    String? displayName,
    String? phone,
  }) async {
    final doc = await _doc(uid).get();
    if (!doc.exists) {
      await createProfile(
        uid: uid,
        email: email,
        displayName: displayName,
        phone: phone,
      );
    }
  }

  @override
  Stream<UserProfile> watchProfile(String uid) {
    return _doc(uid).snapshots().map((doc) {
      final data = doc.data();
      return (
        role: UserRole.fromString(data?['role'] as String?),
        displayName: data?['displayName'] as String?,
        phone: data?['phone'] as String?,
        suspended: data?['suspended'] as bool? ?? false,
      );
    });
  }

  @override
  Stream<List<AppUser>> watchAllUsers() {
    return _db
        .collection('users')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs.map((doc) {
            final data = doc.data();
            return AppUser(
              uid: doc.id,
              email: data['email'] as String?,
              displayName: data['displayName'] as String?,
              phone: data['phone'] as String?,
              hasAccount: data['hasAccount'] as bool? ?? true,
              role: UserRole.fromString(data['role'] as String?),
              suspended: data['suspended'] as bool? ?? false,
            );
          }).toList(),
        );
  }

  @override
  Future<void> updateRole(String uid, UserRole role) {
    return _doc(uid).update({'role': role.name}).queueOffline();
  }

  @override
  Future<void> setSuspended(String uid, bool suspended) {
    return _doc(uid).update({'suspended': suspended}).queueOffline();
  }
}
