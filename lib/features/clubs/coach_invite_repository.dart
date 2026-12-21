import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/config/app_config.dart';
import '../auth/auth_repository.dart';
import 'club_model.dart';
import 'club_repository.dart';
import 'coach_invite_model.dart';

class CoachInviteRepository {
  CoachInviteRepository({
    FirebaseFirestore? firestore,
    AuthRepository? authRepository,
  })  : _firestore = firestore,
        _authRepository = authRepository;

  final FirebaseFirestore? _firestore;
  final AuthRepository? _authRepository;

  FirebaseFirestore get _db => _firestore ?? FirebaseFirestore.instance;

  AuthRepository get _auth => _authRepository ?? AuthRepository();

  CollectionReference<Map<String, dynamic>> get _invites =>
      _db.collection('coachInvites');

  CollectionReference<Map<String, dynamic>> get _clubs =>
      _db.collection('clubs');

  Stream<List<CoachInviteModel>> invitesForClub(String clubId) {
    if (clubId.isEmpty) return Stream.value(const []);
    return _invites.where('clubId', isEqualTo: clubId).snapshots().map(
          (snap) => snap.docs
              .map(CoachInviteModel.fromFirestore)
              .where((invite) => invite.isPending)
              .toList()
            ..sort((a, b) => b.invitedAt.compareTo(a.invitedAt)),
        );
  }

  Stream<List<CoachInviteModel>> invitesForEmail(String email) {
    final normalized = normalizeCoachEmail(email);
    if (normalized.isEmpty) return Stream.value(const []);
    return _invites.where('email', isEqualTo: normalized).snapshots().map(
          (snap) => snap.docs
              .map(CoachInviteModel.fromFirestore)
              .where((invite) => invite.isPending)
              .toList()
            ..sort((a, b) => b.invitedAt.compareTo(a.invitedAt)),
        );
  }

  Future<CoachInviteModel?> inviteById(String inviteId) async {
    if (inviteId.isEmpty) return null;
    final snap = await _invites.doc(inviteId).get();
    if (!snap.exists) return null;
    return CoachInviteModel.fromFirestore(snap);
  }

  Future<void> createInvite({
    required String clubId,
    required String name,
    required String email,
    required String invitedBy,
  }) async {
    final normalized = normalizeCoachEmail(email);
    final inviteId = coachInviteDocId(clubId, normalized);
    await () async {
      final clubSnap = await _clubs.doc(clubId).get();
      if (!clubSnap.exists) {
        throw const ClubCoachException('Không tìm thấy câu lạc bộ');
      }
      final club = ClubModel.fromFirestore(clubSnap);
      final existingSnap = await _invites.doc(inviteId).get();
      final existing = existingSnap.exists
          ? CoachInviteModel.fromFirestore(existingSnap)
          : null;
      final plan = planCoachInviteCreate(
        club: club,
        name: name,
        email: normalized,
        invitedBy: invitedBy,
        invitedAt: DateTime.now(),
        existing: existing,
      );
      await _invites.doc(plan.inviteId).set(plan.invite.toFirestore());
    }()
        .timeout(kClubWriteTimeout);
    await sendInviteEmail(clubId: clubId, email: normalized);
  }

  Future<void> resendInviteEmail({
    required String clubId,
    required String email,
  }) async {
    final normalized = normalizeCoachEmail(email);
    final inviteId = coachInviteDocId(clubId, normalized);
    final snap = await _invites.doc(inviteId).get().timeout(kClubWriteTimeout);
    if (!snap.exists) {
      throw const ClubCoachException('Không tìm thấy lời mời');
    }
    final invite = CoachInviteModel.fromFirestore(snap);
    if (!invite.isPending) {
      throw const ClubCoachException('Lời mời không còn hiệu lực');
    }
    await _invites.doc(inviteId).update({
      'invitedAt': Timestamp.fromDate(DateTime.now()),
    }).timeout(kClubWriteTimeout);
    await sendInviteEmail(clubId: clubId, email: normalized);
  }

  Future<void> cancelInvite({
    required String clubId,
    required String email,
  }) async {
    final inviteId = coachInviteDocId(clubId, email);
    await _invites.doc(inviteId).delete().timeout(kClubWriteTimeout);
  }

  Future<void> sendInviteEmail({
    required String clubId,
    required String email,
  }) async {
    final inviteUrl = AppConfig.inviteUrl.trim();
    if (inviteUrl.isEmpty) {
      throw const ClubCoachException('Thiếu INVITE_URL để gửi lời mời');
    }
    final url = coachInviteContinueUrl(
      inviteUrl: inviteUrl,
      clubId: clubId,
      email: email,
    );
    try {
      await _auth.sendSignInLinkToEmail(email: email, url: url);
    } on FirebaseAuthException catch (e) {
      throw ClubCoachException(
        e.message?.trim().isNotEmpty == true
            ? e.message!.trim()
            : 'Không gửi được email mời. Hãy thử lại.',
      );
    }
  }

  Future<void> acceptInvite({
    required String clubId,
    required String email,
  }) async {
    final normalized = normalizeCoachEmail(email);
    final inviteId = coachInviteDocId(clubId, normalized);
    await _db.runTransaction((tx) async {
      final clubRef = _clubs.doc(clubId);
      final inviteRef = _invites.doc(inviteId);
      final clubSnap = await tx.get(clubRef);
      final inviteSnap = await tx.get(inviteRef);
      if (!clubSnap.exists) {
        throw const ClubCoachException('Không tìm thấy câu lạc bộ');
      }
      if (!inviteSnap.exists) {
        throw const ClubCoachException('Lời mời không còn hiệu lực');
      }
      final club = ClubModel.fromFirestore(clubSnap);
      final invite = CoachInviteModel.fromFirestore(inviteSnap);
      if (!invite.isPending || invite.email != normalized) {
        throw const ClubCoachException('Lời mời không còn hiệu lực');
      }
      if (!club.hasCoachEmail(normalized)) {
        final raw = clubSnap.data() ?? <String, dynamic>{};
        final oldCoaches = raw['coaches'] is List
            ? List<dynamic>.from(raw['coaches'] as List)
            : club.coaches.map((c) => c.toMap()).toList();
        final oldEmails = raw['coachEmails'] is List
            ? List<dynamic>.from(raw['coachEmails'] as List)
            : List<dynamic>.from(club.coachEmails);
        final inviteName = inviteSnap.data()?['name'] ?? invite.name;
        tx.update(clubRef, {
          'coaches': [
            ...oldCoaches,
            {'email': normalized, 'name': inviteName},
          ],
          'coachEmails': [...oldEmails, normalized],
        });
      }
      tx.delete(inviteRef);
    }).timeout(kClubWriteTimeout);
  }

  Future<void> rejectInvite({
    required String clubId,
    required String email,
  }) async {
    final inviteId = coachInviteDocId(clubId, email);
    await _invites.doc(inviteId).delete().timeout(kClubWriteTimeout);
  }
}
