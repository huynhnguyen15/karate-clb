import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../shared/firestore_error.dart';
import 'club_member_model.dart';

class ClubMemberRepository {
  final _collection =
      FirebaseFirestore.instance.collection('club-members');

  Future<void> addMember(ClubMemberModel member) async {
    await _collection.add(member.toFirestore());
  }

  Future<ClubMemberModel?> findByEmail(String email) async {
    final trimmed = email.trim();
    if (trimmed.isEmpty) return null;

    // Rules chỉ cho đọc theo memberEmail khi email đã xác minh.
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.emailVerified != true) return null;

    Future<ClubMemberModel?> query(String value) async {
      final snap = await _collection
          .where('memberEmail', isEqualTo: value)
          .limit(1)
          .get();
      if (snap.docs.isEmpty) return null;
      return ClubMemberModel.fromFirestore(snap.docs.first);
    }

    try {
      final exact = await query(trimmed);
      if (exact != null) return exact;
      final lower = trimmed.toLowerCase();
      if (lower != trimmed) return query(lower);
      return null;
    } on FirebaseException catch (e) {
      if (isPermissionDenied(e)) return null;
      rethrow;
    }
  }

  Future<ClubMemberModel?> findByUserId(String userId) async {
    if (userId.isEmpty) return null;
    final snap =
        await _collection.where('userId', isEqualTo: userId).limit(5).get();
    if (snap.docs.isEmpty) return null;
    return _preferMembership(
        snap.docs.map(ClubMemberModel.fromFirestore).toList());
  }

  Stream<ClubMemberModel?> membershipStream(String userId) {
    if (userId.isEmpty) return Stream.value(null);
    return _collection.where('userId', isEqualTo: userId).snapshots().map((snap) {
      if (snap.docs.isEmpty) return null;
      return _preferMembership(
          snap.docs.map(ClubMemberModel.fromFirestore).toList());
    });
  }

  ClubMemberModel _preferMembership(List<ClubMemberModel> members) {
    for (final m in members) {
      if (m.status == 'active') return m;
    }
    for (final m in members) {
      if (m.status == 'pending') return m;
    }
    return members.first;
  }

  Stream<List<ClubMemberModel>> membersStream(String clubId) {
    return _collection
        .where('clubId', isEqualTo: clubId)
        .orderBy('joinedAt', descending: true)
        .snapshots()
        .map((snap) =>
            snap.docs.map(ClubMemberModel.fromFirestore).toList());
  }

  Stream<List<ClubMemberModel>> allMembersStream() {
    return _collection
        .orderBy('joinedAt', descending: true)
        .snapshots()
        .map((snap) =>
            snap.docs.map(ClubMemberModel.fromFirestore).toList());
  }

  Future<void> updateMemberStatus(String id, String status) async {
    await _collection.doc(id).update({'status': status});
  }

  /// Duyệt thành viên: active trên club-members và ghi CLB vào users/{userId}.
  /// HLV chỉ được update đúng 4 trường CLB; không đọc users.
  Future<void> approveMember(ClubMemberModel member) async {
    await updateMemberStatus(member.id, 'active');
    if (member.userId.isEmpty) return;
    await FirebaseFirestore.instance.collection('users').doc(member.userId).update({
      'clubId': member.clubId,
      'clubName': member.clubName,
      'regionId': member.regionId,
      'regionName': member.regionName,
    });
  }

  Future<void> deleteMember(String id) async {
    await _collection.doc(id).delete();
  }

  /// Xoá mọi club-members của chính user. Gọi lại không hỏng nếu đã xoá.
  Future<void> deleteOwnMemberships(String uid) async {
    if (uid.isEmpty) return;
    final snap = await _collection.where('userId', isEqualTo: uid).get();
    for (final doc in snap.docs) {
      await doc.reference.delete();
    }
  }
}
