import 'package:cloud_firestore/cloud_firestore.dart';

import 'guest_user_model.dart';

class GuestUserRepository {
  final _users = FirebaseFirestore.instance.collection('users');

  Future<void> createUser(GuestUserModel user) async {
    await _users.doc(user.id).set(user.toFirestore());
  }
}
