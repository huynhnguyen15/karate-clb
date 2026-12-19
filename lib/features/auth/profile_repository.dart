import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Firestore update/commit chờ server; hết giờ thì UI mở khoá, ghi có thể xong sau.
const kProfileWriteTimeout = Duration(seconds: 15);

/// Các trường được phép ghi khi sửa hồ sơ. Không gồm role/email/CLB/createdAt.
const kProfileWritableFields = <String>{
  'fullName',
  'phoneNumber',
  'address',
  'visa',
  'visaExpiredDate',
  'trainingPurpose',
  'trainingExperience',
};

const kProfileForbiddenFields = <String>{
  'role',
  'email',
  'clubId',
  'clubName',
  'regionId',
  'regionName',
  'createdAt',
};

/// Lọc payload lưu hồ sơ: chỉ giữ trường được phép, từ chối trường cấm.
Map<String, dynamic> sanitizeProfileUpdate(Map<String, dynamic> fields) {
  final sanitized = <String, dynamic>{};
  for (final entry in fields.entries) {
    if (kProfileForbiddenFields.contains(entry.key)) {
      throw ArgumentError('Không được cập nhật trường ${entry.key}');
    }
    if (!kProfileWritableFields.contains(entry.key)) {
      throw ArgumentError('Trường không hỗ trợ: ${entry.key}');
    }
    sanitized[entry.key] = entry.value;
  }
  if (sanitized.isEmpty) {
    throw ArgumentError('Không có trường để lưu');
  }
  return sanitized;
}

class ProfileRepository {
  ProfileRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore,
        _authOverride = auth;

  final FirebaseFirestore? _firestore;
  final FirebaseAuth? _authOverride;

  FirebaseFirestore get _db => _firestore ?? FirebaseFirestore.instance;
  FirebaseAuth get _auth => _authOverride ?? FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection('users');
  CollectionReference<Map<String, dynamic>> get _members =>
      _db.collection('club-members');

  Future<void> updateFields(String uid, Map<String, dynamic> fields) async {
    final data = sanitizeProfileUpdate(fields);
    await _users.doc(uid).update(data).timeout(kProfileWriteTimeout);
  }

  /// Đổi tên: users.fullName + club-members.memberName trong cùng WriteBatch.
  Future<void> updateFullName(String uid, String fullName) async {
    final name = fullName.trim();
    final data = sanitizeProfileUpdate({'fullName': name});
    await () async {
      final batch = _db.batch();
      batch.update(_users.doc(uid), data);

      final snap = await _members.where('userId', isEqualTo: uid).get();
      for (final doc in snap.docs) {
        batch.update(doc.reference, {'memberName': name});
      }
      await batch.commit();
    }()
        .timeout(kProfileWriteTimeout);

    final user = _auth.currentUser;
    if (user != null && user.uid == uid) {
      try {
        await user.updateDisplayName(name);
      } catch (_) {
        // Batch đã commit; displayName chỉ là bản sao trên Auth.
      }
    }
  }
}
