import 'package:clb_app/features/auth/auth_provider.dart';
import 'package:clb_app/features/clubs/club_model.dart';
import 'package:clb_app/features/clubs/club_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

ClubModel _club(String id) {
  return ClubModel(
    id: id,
    name: id,
    regionId: 'kanto',
    regionName: 'Kanto',
    coaches: const [ClubCoach(email: 'hlv@mail.com', name: 'Hải')],
    coachEmails: const ['hlv@mail.com'],
    createdAt: DateTime(2024, 1, 1),
  );
}

Future<void> _waitForPref(ProviderContainer container, String? expected) async {
  for (var i = 0; i < 50; i++) {
    if (container.read(selectedClubIdPrefProvider) == expected) return;
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const uid = 'uid-coach';
  const prefKey = 'selected_club_id_$uid';

  setUp(() {
    SharedPreferences.setMockInitialValues({prefKey: 'club-b'});
  });

  test(
    'prefs lưu CLB B, clubs [A,B] đã có sẵn trước khi đăng nhập thì vẫn là B',
    () async {
      final clubs = [_club('club-a'), _club('club-b')];
      final container = ProviderContainer(
        overrides: [
          currentUidProvider.overrideWith((ref) => uid),
          coachClubsProvider.overrideWith((ref) => clubs),
        ],
      );
      addTearDown(container.dispose);

      // Danh sách CLB public đã có trước khi notifier đọc xong prefs.
      expect(container.read(coachClubsProvider).map((c) => c.id), [
        'club-a',
        'club-b',
      ]);

      await _waitForPref(container, 'club-b');

      expect(container.read(selectedClubIdPrefProvider), 'club-b');
      expect(container.read(selectedClubIdProvider), 'club-b');

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(prefKey), 'club-b');
    },
  );

  test('_load không đè lựa chọn người dùng vừa bấm trong lúc đang đọc',
      () async {
    final container = ProviderContainer(
      overrides: [
        currentUidProvider.overrideWith((ref) => uid),
        coachClubsProvider.overrideWith(
          (ref) => [_club('club-a'), _club('club-b')],
        ),
      ],
    );
    addTearDown(container.dispose);

    final notifier = container.read(selectedClubIdPrefProvider.notifier);
    await notifier.select('club-a');
    await _waitForPref(container, 'club-a');
    await Future<void>.delayed(const Duration(milliseconds: 30));

    expect(container.read(selectedClubIdPrefProvider), 'club-a');
    expect(container.read(selectedClubIdProvider), 'club-a');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(prefKey), 'club-a');
  });
}
