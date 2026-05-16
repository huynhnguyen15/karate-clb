import 'package:cloud_firestore/cloud_firestore.dart';

import 'club_model.dart';

class ClubRepository {
  final _collection = FirebaseFirestore.instance.collection('clubs');

  Stream<List<ClubModel>> clubsStream() {
    return _collection
        .orderBy('createdAt')
        .snapshots()
        .map((snap) => snap.docs.map(ClubModel.fromFirestore).toList());
  }

  Future<String> addClub(ClubModel club) async {
    final doc = await _collection.add(club.toFirestore());
    return doc.id;
  }

  Future<void> updateClub(ClubModel club) async {
    await _collection.doc(club.id).update({
      'name': club.name,
      'regionId': club.regionId,
      'regionName': club.regionName,
      'coachName': club.coachName,
    });
  }

  Future<void> deleteClub(String id) async {
    await _collection.doc(id).delete();
  }
}
