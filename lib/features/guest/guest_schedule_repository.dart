import 'package:cloud_firestore/cloud_firestore.dart';

import 'guest_schedule_model.dart';

class GuestScheduleRepository {
  final _col = FirebaseFirestore.instance.collection('schedules');

  Stream<List<GuestScheduleModel>> publicSchedulesStream() {
    return _col
        .where('isPublic', isEqualTo: true)
        .orderBy('date')
        .snapshots()
        .map((s) => s.docs.map(GuestScheduleModel.fromFirestore).toList());
  }
}
