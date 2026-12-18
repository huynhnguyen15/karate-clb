import 'package:cloud_firestore/cloud_firestore.dart';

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

    Future<ClubMemberModel?> query(String value) async {
      final snap = await _collection
          .where('memberEmail', isEqualTo: value)
          .limit(1)
          .get();
      if (snap.docs.isEmpty) return null;
      return ClubMemberModel.fromFirestore(snap.docs.first);
    }

    final exact = await query(trimmed);
    if (exact != null) return exact;
    final lower = trimmed.toLowerCase();
    if (lower != trimmed) return query(lower);
    return null;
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

  Future<void> deleteMember(String id) async {
    await _collection.doc(id).delete();
  }
}
