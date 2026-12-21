import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/config/app_config.dart';
import 'club_model.dart';
import 'club_repository.dart';

const kCoachInvitePending = 'pending';

class CoachInviteModel {
  final String id;
  final String clubId;
  final String clubName;
  final String email;
  final String name;
  final String invitedBy;
  final DateTime invitedAt;
  final String status;

  const CoachInviteModel({
    required this.id,
    required this.clubId,
    required this.clubName,
    required this.email,
    required this.name,
    required this.invitedBy,
    required this.invitedAt,
    required this.status,
  });

  bool get isPending => status == kCoachInvitePending;

  factory CoachInviteModel.fromFirestore(DocumentSnapshot doc) {
    final raw = doc.data();
    final data = raw is Map<String, dynamic>
        ? raw
        : (raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{});
    return CoachInviteModel.fromMap(doc.id, data);
  }

  factory CoachInviteModel.fromMap(String id, Map<String, dynamic> data) {
    return CoachInviteModel(
      id: id,
      clubId: _asString(data['clubId']),
      clubName: _asString(data['clubName']),
      email: normalizeCoachEmail(_asString(data['email'])),
      name: _asString(data['name']),
      invitedBy: _asString(data['invitedBy']),
      invitedAt: _asDate(data['invitedAt']),
      status: _asString(data['status']),
    );
  }

  Map<String, dynamic> toFirestore() => {
        'clubId': clubId,
        'clubName': clubName,
        'email': email,
        'name': name,
        'invitedBy': invitedBy,
        'invitedAt': Timestamp.fromDate(invitedAt),
        'status': status,
      };
}

class CoachInviteLink {
  final String clubId;
  final String email;

  const CoachInviteLink({required this.clubId, required this.email});
}

class CoachInviteCreatePlan {
  final String inviteId;
  final CoachInviteModel invite;
  final List<String> clubCoachEmails;

  const CoachInviteCreatePlan({
    required this.inviteId,
    required this.invite,
    required this.clubCoachEmails,
  });

  bool get touchesClub => false;
}

String coachInviteDocId(String clubId, String email) {
  return '${clubId.trim()}_${normalizeCoachEmail(email)}';
}

String coachInviteContinueUrl({
  required String inviteUrl,
  required String clubId,
  required String email,
}) {
  final base = inviteUrl.trim().replaceAll(RegExp(r'/+$'), '');
  final encodedClub = Uri.encodeQueryComponent(clubId.trim());
  final encodedEmail = Uri.encodeQueryComponent(normalizeCoachEmail(email));
  return '$base/#/coach-invite?clubId=$encodedClub&email=$encodedEmail';
}

String defaultCoachInviteContinueUrl({
  required String clubId,
  required String email,
}) {
  return coachInviteContinueUrl(
    inviteUrl: AppConfig.inviteUrl,
    clubId: clubId,
    email: email,
  );
}

/// Lấy clubId/email từ link mời, kể cả hash `#/coach-invite?...` và query Firebase.
CoachInviteLink parseCoachInviteLink(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) {
    return const CoachInviteLink(clubId: '', email: '');
  }
  final uri = Uri.tryParse(trimmed);
  if (uri == null) {
    return const CoachInviteLink(clubId: '', email: '');
  }

  final fromQuery = _linkFromParams(uri.queryParameters);
  final fromFragment = _linkFromFragment(uri.fragment);
  final continueUrl = uri.queryParameters['continueUrl'] ??
      uri.queryParameters['continue_url'] ??
      '';
  final fromContinue = continueUrl.isEmpty
      ? const CoachInviteLink(clubId: '', email: '')
      : parseCoachInviteLink(Uri.decodeComponent(continueUrl));

  return CoachInviteLink(
    clubId: _firstNonEmpty([
      fromQuery.clubId,
      fromFragment.clubId,
      fromContinue.clubId,
    ]),
    email: normalizeCoachEmail(_firstNonEmpty([
      fromQuery.email,
      fromFragment.email,
      fromContinue.email,
    ])),
  );
}

CoachInviteCreatePlan planCoachInviteCreate({
  required ClubModel club,
  required String name,
  required String email,
  required String invitedBy,
  required DateTime invitedAt,
  CoachInviteModel? existing,
}) {
  final coach = _requireInvitee(name: name, email: email);
  if (club.hasCoachEmail(coach.email)) {
    throw const ClubCoachException('Email HLV đã có trong câu lạc bộ này');
  }
  if (existing != null && existing.isPending) {
    throw const ClubCoachException(
      'Đã có lời mời đang chờ. Hãy gửi lại email từ danh sách.',
    );
  }
  final invite = CoachInviteModel(
    id: coachInviteDocId(club.id, coach.email),
    clubId: club.id,
    clubName: club.name,
    email: coach.email,
    name: coach.name,
    invitedBy: invitedBy,
    invitedAt: invitedAt,
    status: kCoachInvitePending,
  );
  return CoachInviteCreatePlan(
    inviteId: invite.id,
    invite: invite,
    clubCoachEmails: List<String>.from(club.coachEmails),
  );
}

List<ClubCoach> coachesAfterAcceptingInvite({
  required List<ClubCoach> current,
  required String email,
  required String name,
}) {
  final normalized = normalizeCoachEmail(email);
  if (normalized.isEmpty) {
    throw const ClubCoachException('Vui lòng nhập email');
  }
  if (current.any((c) => c.email == normalized)) {
    return normalizeCoachList(current);
  }
  return normalizeCoachList([
    ...current,
    ClubCoach(email: normalized, name: name.trim()),
  ]);
}

bool inviteEmailMatchesUser({
  required String inviteEmail,
  required String? userEmail,
}) {
  final invite = normalizeCoachEmail(inviteEmail);
  final user = normalizeCoachEmail(userEmail);
  return invite.isNotEmpty && invite == user;
}

ClubCoach _requireInvitee({required String name, required String email}) {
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

CoachInviteLink _linkFromFragment(String fragment) {
  if (fragment.isEmpty) {
    return const CoachInviteLink(clubId: '', email: '');
  }
  final normalized = fragment.startsWith('/') ? fragment : '/$fragment';
  final uri = Uri.tryParse(normalized);
  if (uri == null) {
    return const CoachInviteLink(clubId: '', email: '');
  }
  return _linkFromParams(uri.queryParameters);
}

CoachInviteLink _linkFromParams(Map<String, String> params) {
  return CoachInviteLink(
    clubId: (params['clubId'] ?? '').trim(),
    email: normalizeCoachEmail(params['email']),
  );
}

String _firstNonEmpty(List<String> values) {
  for (final value in values) {
    if (value.trim().isNotEmpty) return value.trim();
  }
  return '';
}

String _asString(dynamic value) {
  if (value == null) return '';
  return value.toString();
}

DateTime _asDate(dynamic value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  return DateTime.fromMillisecondsSinceEpoch(0);
}
