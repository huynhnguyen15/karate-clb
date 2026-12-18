import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'guest_schedule_model.dart';
import 'guest_schedule_repository.dart';

final guestScheduleRepositoryProvider =
    Provider<GuestScheduleRepository>((ref) => GuestScheduleRepository());

final publicSchedulesStreamProvider =
    StreamProvider<List<GuestScheduleModel>>((ref) {
  return ref.watch(guestScheduleRepositoryProvider).publicSchedulesStream();
});

final guestSelectedRegionProvider = StateProvider<String?>((ref) => null);
final guestSelectedClubProvider = StateProvider<String?>((ref) => null);
final guestSearchQueryProvider = StateProvider<String>((ref) => '');

// Unique region names derived from loaded schedules
final guestAvailableRegionsProvider = Provider<List<String>>((ref) {
  final schedules = ref.watch(publicSchedulesStreamProvider).valueOrNull ?? [];
  final regions = schedules
      .map((s) => s.regionName)
      .where((r) => r.isNotEmpty)
      .toSet()
      .toList();
  regions.sort();
  return regions;
});

// Clubs filtered by selected region
final guestAvailableClubsProvider = Provider<List<String>>((ref) {
  final schedules = ref.watch(publicSchedulesStreamProvider).valueOrNull ?? [];
  final selectedRegion = ref.watch(guestSelectedRegionProvider);
  final clubs = schedules
      .where((s) => selectedRegion == null || s.regionName == selectedRegion)
      .map((s) => s.clubName)
      .where((c) => c.isNotEmpty)
      .toSet()
      .toList();
  clubs.sort();
  return clubs;
});

final filteredPublicSchedulesProvider = Provider<List<GuestScheduleModel>>((ref) {
  final all = ref.watch(publicSchedulesStreamProvider).valueOrNull ?? [];
  final region = ref.watch(guestSelectedRegionProvider);
  final club = ref.watch(guestSelectedClubProvider);
  final query = ref.watch(guestSearchQueryProvider).toLowerCase().trim();

  return all.where((s) {
    if (region != null && s.regionName.toLowerCase() != region.toLowerCase()) {
      return false;
    }
    if (club != null && s.clubName.toLowerCase() != club.toLowerCase()) {
      return false;
    }
    if (query.isNotEmpty &&
        !s.title.toLowerCase().contains(query) &&
        !s.clubName.toLowerCase().contains(query)) {
      return false;
    }
    return true;
  }).toList();
});
