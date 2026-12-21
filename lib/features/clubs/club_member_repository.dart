import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../shared/firestore_error.dart';
import 'club_join_request.dart';
import 'club_member_model.dart';
import 'club_model.dart';

class ClubMemberRepository implements ClubMemberJoinStore {
  final _collection =
      FirebaseFirestore.instance.collection('club-members');

  @override
  Future<void> addMember(ClubMemberModel member) async {
    await _collection.add(member.toFirestore());
  }

  /// Gửi đăng ký pending. Dùng chung `/club/join`, `/signup`, `/onboarding`.
  Future<void> requestPendingJoin({
    required String userId,
    required String memberName,
    required String memberEmail,
    required ClubModel club,
  }) {
    return requestPendingClubJoin(
      store: this,
      userId: userId,
      memberName: memberName,
      memberEmail: memberEmail,
      club: club,
    );
  }

  @override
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

  @override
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
    // where clubId + orderBy joinedAt cần composite index; production trả
    // FAILED_PRECONDITION. Lọc clubId rồi sắp xếp joinedAt trên client.
    return _collection.where('clubId', isEqualTo: clubId).snapshots().map((snap) {
      final members = snap.docs.map(ClubMemberModel.fromFirestore).toList();
      members.sort((a, b) => b.joinedAt.compareTo(a.joinedAt));
      return members;
    });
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
  /// Ghi cùng một WriteBatch: users không còn thì không đổi status.
  Future<void> approveMember(ClubMemberModel member) async {
    final batch = FirebaseFirestore.instance.batch();
    batch.update(_collection.doc(member.id), {'status': 'active'});
    if (member.userId.isNotEmpty) {
      batch.update(
        FirebaseFirestore.instance.collection('users').doc(member.userId),
        {
          'clubId': member.clubId,
          'clubName': member.clubName,
          'regionId': member.regionId,
          'regionName': member.regionName,
        },
      );
    }
    try {
      await batch.commit();
    } on FirebaseException catch (e) {
      if (e.code == 'not-found' || e.code == 'permission-denied') {
        throw const ApproveMemberException(kAccountGoneApproveMessage);
      }
      rethrow;
    }
  }

  Future<void> deleteMember(String id) async {
    await _collection.doc(id).delete();
  }

  /// ID document club-members của user. Dùng trước khi xoá membership.
  Future<List<String>> ownMembershipIds(String uid) async {
    if (uid.isEmpty) return const [];
    final snap = await _collection.where('userId', isEqualTo: uid).get();
    return snap.docs.map((doc) => doc.id).toList();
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

const kAccountGoneApproveMessage =
    'Tài khoản này không còn. Hãy từ chối đăng ký.';

class ApproveMemberException implements Exception {
  final String message;

  const ApproveMemberException(this.message);

  @override
  String toString() => message;
}
