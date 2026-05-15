import 'package:cloud_firestore/cloud_firestore.dart';

import 'session_model.dart';

class ScheduleRepository {
  final _collection = FirebaseFirestore.instance.collection('sessions');

  Stream<List<SessionModel>> sessionsStream() {
    return _collection
        .orderBy('date')
        .snapshots()
        .map((snap) => snap.docs.map(SessionModel.fromFirestore).toList());
  }

  Future<void> addSession(SessionModel session) async {
    await _collection.add(session.toFirestore());
  }

  Future<void> updateSession(SessionModel session) async {
    await _collection.doc(session.id).update(session.toFirestore());
  }

  Future<void> deleteSession(String id) async {
    await _collection.doc(id).delete();
  }
}
