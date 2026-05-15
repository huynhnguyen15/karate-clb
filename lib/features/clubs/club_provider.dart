import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'club_member_repository.dart';
import 'club_model.dart';
import 'club_repository.dart';

final clubRepositoryProvider = Provider<ClubRepository>((ref) {
  return ClubRepository();
});

final clubsStreamProvider = StreamProvider<List<ClubModel>>((ref) {
  return ref.watch(clubRepositoryProvider).clubsStream();
});

final clubMemberRepositoryProvider = Provider<ClubMemberRepository>((ref) {
  return ClubMemberRepository();
});
