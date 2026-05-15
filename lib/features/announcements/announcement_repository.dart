import 'package:cloud_firestore/cloud_firestore.dart';

import 'announcement_model.dart';

class AnnouncementRepository {
  final _collection = FirebaseFirestore.instance.collection('announcements');

  Stream<List<AnnouncementModel>> announcementsStream() {
    return _collection
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(AnnouncementModel.fromFirestore).toList());
  }

  Future<void> addAnnouncement(AnnouncementModel a) async {
    await _collection.add(a.toFirestore());
  }

  Future<void> updateAnnouncement(AnnouncementModel a) async {
    await _collection.doc(a.id).update(a.toFirestore());
  }

  Future<void> deleteAnnouncement(String id) async {
    await _collection.doc(id).delete();
  }
}
