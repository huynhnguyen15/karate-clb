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

  /// Gỡ uid khỏi mọi nhóm. Gọi lại không hỏng nếu đã gỡ.
  Future<void> removeUidFromAllGroups(String uid) async {
    if (uid.isEmpty) return;
    final snap = await _collection.get();
    for (final doc in snap.docs) {
      final ids = List<String>.from(doc.data()['memberIds'] as List? ?? const []);
      if (!ids.contains(uid)) continue;
      await doc.reference.update({
        'memberIds': FieldValue.arrayRemove([uid]),
      });
    }
  }
}
