import 'package:cloud_firestore/cloud_firestore.dart';

import 'club_member_model.dart';

class ClubMemberRepository {
  final _collection =
      FirebaseFirestore.instance.collection('club-members');

  Future<void> addMember(ClubMemberModel member) async {
    await _collection.add(member.toFirestore());
  }

  Stream<List<ClubMemberModel>> membersStream(String clubId) {
    return _collection
        .where('clubId', isEqualTo: clubId)
        .orderBy('joinedAt', descending: true)
        .snapshots()
        .map((snap) =>
            snap.docs.map(ClubMemberModel.fromFirestore).toList());
  }
}
