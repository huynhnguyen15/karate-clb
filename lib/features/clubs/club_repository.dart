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

  Future<void> addClub(ClubModel club) async {
    await _collection.add(club.toFirestore());
  }
}
