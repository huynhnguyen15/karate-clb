import 'package:cloud_firestore/cloud_firestore.dart';

import 'club_model.dart';

const kClubWriteTimeout = Duration(seconds: 15);
const kFirestoreBatchLimit = 500;

class ClubCoachException implements Exception {
  final String message;
  const ClubCoachException(this.message);

  @override
  String toString() => message;
}

class ClubRepository {
  ClubRepository({FirebaseFirestore? firestore}) : _firestore = firestore;

  final FirebaseFirestore? _firestore;

  FirebaseFirestore get _db => _firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _db.collection('clubs');

  Stream<List<ClubModel>> clubsStream() {
    return _collection.orderBy('createdAt').snapshots().map(
          (snap) => snap.docs.map(ClubModel.fromFirestore).toList(),
        );
  }

  Stream<ClubModel?> clubStream(String id) {
    return _collection.doc(id).snapshots().map((doc) {
      if (!doc.exists) return null;
      return ClubModel.fromFirestore(doc);
    });
  }

  Future<String> addClub({
    required String name,
    required String regionId,
    required String regionName,
    int? colorValue,
  }) async {
    final club = ClubModel(
      id: '',
      name: name.trim(),
      regionId: regionId,
      regionName: regionName,
      coaches: const [],
      coachEmails: const [],
      colorValue: colorValue,
      createdAt: DateTime.now(),
    );
    final doc = await _collection.add(club.toFirestore()).timeout(kClubWriteTimeout);
    return doc.id;
  }

  Future<void> updateClubColor({
    required String clubId,
    required int colorValue,
  }) async {
    await _collection
        .doc(clubId)
        .update({'colorValue': colorValue}).timeout(kClubWriteTimeout);
    await _propagateClubColor(clubId: clubId, colorValue: colorValue);
  }

  Future<void> updateClubInfo({
    required String clubId,
    required String name,
    required String regionId,
    required String regionName,
  }) async {
    final trimmedName = name.trim();
    await () async {
      await _collection.doc(clubId).update({
        'name': trimmedName,
        'regionId': regionId,
        'regionName': regionName,
      });
      await _propagateClubIdentity(
        clubId: clubId,
        clubName: trimmedName,
        regionId: regionId,
        regionName: regionName,
      );
    }()
        .timeout(kClubWriteTimeout);
  }

  Future<void> addCoach({
    required String clubId,
    required String name,
    required String email,
  }) {
    return _mutateCoaches(clubId, (current) {
      final coach = _requireCoach(name: name, email: email);
      if (current.any((c) => c.email == coach.email)) {
        throw const ClubCoachException('Email HLV đã có trong câu lạc bộ này');
      }
      return [...current, coach];
    });
  }

  Future<void> updateCoach({
    required String clubId,
    required String currentEmail,
    required String name,
    required String email,
  }) {
    return _mutateCoaches(clubId, (current) {
      final oldEmail = normalizeCoachEmail(currentEmail);
      final coach = _requireCoach(name: name, email: email);
      final index = current.indexWhere((c) => c.email == oldEmail);
      if (index < 0) {
        throw const ClubCoachException('Không tìm thấy huấn luyện viên');
      }
      if (coach.email != oldEmail &&
          current.any((c) => c.email == coach.email)) {
        throw const ClubCoachException('Email HLV đã có trong câu lạc bộ này');
      }
      final next = [...current];
      next[index] = coach;
      return next;
    });
  }

  Future<void> removeCoach({
    required String clubId,
    required String email,
  }) {
    return _mutateCoaches(clubId, (current) {
      final target = normalizeCoachEmail(email);
      final next = current.where((c) => c.email != target).toList();
      if (next.length == current.length) {
        throw const ClubCoachException('Không tìm thấy huấn luyện viên');
      }
      return next;
    });
  }

  Future<void> deleteClub(String id) async {
    await _collection.doc(id).delete().timeout(kClubWriteTimeout);
  }

  Future<void> _mutateCoaches(
    String clubId,
    List<ClubCoach> Function(List<ClubCoach> current) mutate,
  ) async {
    await _db.runTransaction((tx) async {
      final ref = _collection.doc(clubId);
      final snap = await tx.get(ref);
      if (!snap.exists) {
        throw const ClubCoachException('Không tìm thấy câu lạc bộ');
      }
      final club = ClubModel.fromFirestore(snap);
      final next = normalizeCoachList(mutate(club.coaches));
      final payload = <String, dynamic>{
        'coaches': next.map((c) => c.toMap()).toList(),
        'coachEmails': coachEmailsOf(next),
      };
      if (club.usesLegacyCoachFields) {
        payload['coachEmail'] = FieldValue.delete();
        payload['coachName'] = FieldValue.delete();
        payload['coachUid'] = FieldValue.delete();
      }
      tx.update(ref, payload);
    }).timeout(kClubWriteTimeout);
  }

  Future<void> _propagateClubColor({
    required String clubId,
    required int colorValue,
  }) async {
    final sessions = await _db
        .collection('sessions')
        .where('clubId', isEqualTo: clubId)
        .get();
    final refs = sessions.docs.map((d) => d.reference).toList();
    for (var i = 0; i < refs.length; i += kFirestoreBatchLimit) {
      final end = (i + kFirestoreBatchLimit < refs.length)
          ? i + kFirestoreBatchLimit
          : refs.length;
      final batch = _db.batch();
      for (final ref in refs.sublist(i, end)) {
        batch.update(ref, {'clubColorValue': colorValue});
      }
      await batch.commit();
    }
  }

  Future<void> _propagateClubIdentity({
    required String clubId,
    required String clubName,
    required String regionId,
    required String regionName,
  }) async {
    final members = await _db
        .collection('club-members')
        .where('clubId', isEqualTo: clubId)
        .get();
    final users =
        await _db.collection('users').where('clubId', isEqualTo: clubId).get();

    final updates = <DocumentReference<Map<String, dynamic>>>[
      ...members.docs.map((d) => d.reference),
      ...users.docs.map((d) => d.reference),
    ];
    final data = {
      'clubName': clubName,
      'regionId': regionId,
      'regionName': regionName,
    };

    for (var i = 0; i < updates.length; i += kFirestoreBatchLimit) {
      final end = (i + kFirestoreBatchLimit < updates.length)
          ? i + kFirestoreBatchLimit
          : updates.length;
      final batch = _db.batch();
      for (final ref in updates.sublist(i, end)) {
        batch.update(ref, data);
      }
      await batch.commit();
    }
  }

  ClubCoach _requireCoach({required String name, required String email}) {
    final trimmedName = name.trim();
    final normalized = normalizeCoachEmail(email);
    if (trimmedName.isEmpty) {
      throw const ClubCoachException('Vui lòng nhập tên HLV');
    }
    if (normalized.isEmpty) {
      throw const ClubCoachException('Vui lòng nhập email');
    }
    return ClubCoach(email: normalized, name: trimmedName);
  }
}
