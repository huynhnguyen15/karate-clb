import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import 'guest_schedule_model.dart';

class GuestScheduleRepository {
  final _sessions = FirebaseFirestore.instance.collection('sessions');
  final _clubs = FirebaseFirestore.instance.collection('clubs');

  /// Public practice sessions live in `sessions` (groupIds contains `all`).
  /// Club docs supply the region name shown in the guest filters.
  Stream<List<GuestScheduleModel>> publicSchedulesStream() {
    final controller = StreamController<List<GuestScheduleModel>>();
    QuerySnapshot<Map<String, dynamic>>? clubsSnap;
    QuerySnapshot<Map<String, dynamic>>? sessionsSnap;

    void emit() {
      if (clubsSnap == null || sessionsSnap == null || controller.isClosed) {
        return;
      }

      final regionByClubId = <String, String>{};
      final regionByRegionId = <String, String>{};
      for (final doc in clubsSnap!.docs) {
        final data = doc.data();
        final regionName = data['regionName'] as String? ?? '';
        final regionId = data['regionId'] as String? ?? '';
        if (regionName.isEmpty) continue;
        regionByClubId[doc.id] = regionName;
        if (regionId.isNotEmpty) regionByRegionId[regionId] = regionName;
      }

      final list = <GuestScheduleModel>[];
      for (final doc in sessionsSnap!.docs) {
        final data = doc.data();
        final groups =
            List<String>.from(data['groupIds'] as List? ?? const ['all']);
        final isPublic = groups.isEmpty || groups.contains('all');
        if (!isPublic) continue;
        final date = data['date'];
        if (date is! Timestamp) continue;
        final clubId = data['clubId'] as String? ?? '';
        final regionId = data['regionId'] as String? ?? '';
        list.add(
          GuestScheduleModel(
            id: doc.id,
            title: data['title'] as String? ?? '',
            clubId: clubId,
            clubName: data['clubName'] as String? ?? '',
            regionId: regionId,
            regionName:
                regionByClubId[clubId] ?? regionByRegionId[regionId] ?? '',
            date: date.toDate(),
            startTime: data['startTime'] as String? ?? '',
            endTime: data['endTime'] as String? ?? '',
            description: data['notes'] as String? ?? '',
            isPublic: true,
          ),
        );
      }
      controller.add(list);
    }

    final subscriptions = <StreamSubscription<dynamic>>[
      _clubs.snapshots().listen(
        (snap) {
          clubsSnap = snap;
          emit();
        },
        onError: controller.addError,
      ),
      _sessions.orderBy('date').snapshots().listen(
        (snap) {
          sessionsSnap = snap;
          emit();
        },
        onError: controller.addError,
      ),
    ];
    controller.onCancel = () {
      for (final subscription in subscriptions) {
        subscription.cancel();
      }
    };
    return controller.stream;
  }
}
