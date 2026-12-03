import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/user_role.dart';

abstract class UsersRemoteDataSource {
  Future<void> createProfile({
    required String uid,
    required String email,
    String? displayName,
  });

  Stream<UserRole> watchRole(String uid);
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
  }) {
    return _doc(uid).set({
      'email': email,
      'displayName': displayName,
      'role': UserRole.pending.name, // دايمًا pending عند التسجيل
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Stream<UserRole> watchRole(String uid) {
    return _doc(uid).snapshots().map(
          (doc) => UserRole.fromString(doc.data()?['role'] as String?),
        );
  }
}