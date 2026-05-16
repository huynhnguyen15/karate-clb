import 'package:cloud_firestore/cloud_firestore.dart';

import 'registration_model.dart';

class RegistrationRepository {
  final _collection =
      FirebaseFirestore.instance.collection('registrations');

  Stream<List<RegistrationModel>> registrationsStream() {
    return _collection
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map(RegistrationModel.fromFirestore).toList());
  }

  Future<void> addRegistration(RegistrationModel r) async {
    await _collection.add(r.toFirestore());
  }

  Future<void> deleteRegistration(String id) async {
    await _collection.doc(id).delete();
  }

  Future<void> approveRegistration(String id) async {
    await _collection.doc(id).update({'status': 'approved'});
  }
}
