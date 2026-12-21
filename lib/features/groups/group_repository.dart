import 'package:cloud_firestore/cloud_firestore.dart';

import 'group_model.dart';

class GroupRepository {
  final _collection = FirebaseFirestore.instance.collection('groups');

  Stream<List<GroupModel>> groupsStream() {
    return _collection
        .orderBy('createdAt')
        .snapshots()
        .map((snap) => snap.docs.map(GroupModel.fromFirestore).toList());
  }

  Future<void> addGroup(GroupModel group) async {
    await _collection.add(group.toFirestore());
  }

  Future<void> updateGroup(GroupModel group) async {
    await _collection.doc(group.id).update({
      'name': group.name,
      'colorValue': group.colorValue,
    });
  }

  Future<void> deleteGroup(String id) async {
    await _collection.doc(id).delete();
  }

  Future<void> addMemberToGroup(String groupId, String memberId) async {
    await _collection.doc(groupId).update({
      'memberIds': FieldValue.arrayUnion([memberId]),
    });
  }

  Future<void> removeMemberFromGroup(String groupId, String memberId) async {
    await _collection.doc(groupId).update({
      'memberIds': FieldValue.arrayRemove([memberId]),
    });
  }

  /// Gỡ uid và ID club-members của mình khỏi mọi nhóm.
  /// Mỗi update chỉ gỡ đúng 1 ID. Gọi lại không hỏng nếu đã gỡ.
  Future<void> removeOwnIdsFromAllGroups({
    required String uid,
    required Iterable<String> memberDocIds,
  }) async {
    final toRemove = <String>{
      if (uid.isNotEmpty) uid,
      ...memberDocIds.where((id) => id.isNotEmpty),
    };
    if (toRemove.isEmpty) return;
    final snap = await _collection.get();
    for (final doc in snap.docs) {
      final ids =
          List<String>.from(doc.data()['memberIds'] as List? ?? const []);
      for (final id in toRemove) {
        if (!ids.contains(id)) continue;
        await doc.reference.update({
          'memberIds': FieldValue.arrayRemove([id]),
        });
        ids.remove(id);
      }
    }
  }
}

/// ID cần gỡ khỏi một nhóm: uid và/hoặc document club-members của mình.
List<String> ownGroupMemberIdsToRemove({
  required List<String> memberIds,
  required String uid,
  required Set<String> ownMemberDocIds,
}) {
  return memberIds
      .where((id) => id == uid || ownMemberDocIds.contains(id))
      .toList();
}
