import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/auth_provider.dart';
import '../../features/auth/sign_out.dart';
import '../../features/clubs/club_model.dart';
import '../../features/clubs/club_provider.dart';
import '../open_library.dart';
import 'app_page_header.dart';
import 'app_version_label.dart';

const kDrawerBackground = Color(0xFFFFFFFF);
const kDrawerText = Color(0xFF333333);
const kDrawerMuted = Color(0xFF767676);
const kDrawerAccent = Color(0xFF1565C0);
const kDrawerLibraryBorder = Color(0xFFD9D9D9);
const kDrawerDivider = Color(0xFFDCDCDC);
const kDrawerChevron = Color(0xFF9B9B9B);
const kDrawerLogout = Color(0xFFB3261E);
const kDrawerMaxWidth = 440.0;

class AppDrawer extends ConsumerWidget {
  const AppDrawer({super.key});

  Future<void> _logout(BuildContext context, WidgetRef ref) async {
    final router = GoRouter.of(context);
    Navigator.of(context).pop();
    await signOutAndShowLoggedOut(ref: ref, router: router);
  }

  void _go(BuildContext context, String route, {bool push = false}) {
    if (push) {
      context.push(route);
    } else {
      context.go(route);
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isGuest = ref.watch(isGuestProvider);
    final isAdmin = ref.watch(isAdminProvider);
    final isCoach = ref.watch(isCoachProvider);
    final isMember = ref.watch(isMemberProvider);
    final profileAsync = ref.watch(userProfileProvider);
    final profile = profileAsync.valueOrNull;
    final membership = ref.watch(effectiveClubMembershipProvider);
    final currentRoute = GoRouterState.of(context).uri.path;
    final profileLoaded = profileAsync.hasValue;
    final hasProfile = profile != null;
    final roleReady = isGuest ? true : ref.watch(roleReadyProvider);
    final coachClubs =
        isCoach ? ref.watch(coachClubsProvider) : const <ClubModel>[];
    final selectedClub =
        isCoach ? ref.watch(selectedCoachClubProvider) : null;
    final statusChip = _statusChipForMember(
      isMember: isMember,
      membership: membership,
    );
    final sections = _sectionsForRole(
      context: context,
      ref: ref,
      isGuest: isGuest,
      isAdmin: isAdmin,
      isCoach: isCoach,
      isMember: isMember,
      hasProfile: hasProfile,
      profileLoaded: profileLoaded,
      membership: membership,
      currentRoute: currentRoute,
      roleReady: roleReady,
      coachClubs: coachClubs,
      selectedClub: selectedClub,
    );

    final screenWidth = MediaQuery.sizeOf(context).width;
    final drawerWidth =
        screenWidth < kDrawerMaxWidth ? screenWidth : kDrawerMaxWidth;

    return Drawer(
      width: drawerWidth,
      backgroundColor: kDrawerBackground,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppPageHeader(
              statusChip: statusChip,
              closeTooltip: 'Đóng menu',
              onClose: () => Navigator.of(context).pop(),
              backgroundColor: kDrawerBackground,
              closeIconColor: kDrawerMuted,
              accentColor: kDrawerAccent,
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  const Padding(
                    padding: EdgeInsets.fromLTRB(12, 14, 12, 8),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: _LibraryTile(),
                    ),
                  ),
                  for (var s = 0; s < sections.length; s++) ...[
                    _SectionHeader(title: sections[s].title),
                    for (final item in sections[s].items)
                      _MenuRow(item: item),
                  ],
                ],
              ),
            ),
            const AppVersionLabel(
              color: kDrawerMuted,
              fontSize: 12,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickCoachClub(
    BuildContext context,
    WidgetRef ref,
    List<ClubModel> clubs,
  ) async {
    final selectedId = ref.read(selectedClubIdProvider);
    final picked = await showModalBottomSheet<String>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Text(
                'Chọn câu lạc bộ',
                style: Theme.of(sheetContext)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              for (final club in clubs)
                ListTile(
                  title: Text(club.name),
                  subtitle: Text(club.regionName),
                  trailing: club.id == selectedId
                      ? const Icon(Icons.check)
                      : null,
                  onTap: () => Navigator.pop(sheetContext, club.id),
                ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
    if (picked != null) {
      await ref.read(selectedClubIdPrefProvider.notifier).select(picked);
    }
  }

  String? _statusChipForMember({
    required bool isMember,
    required MyClubMembership membership,
  }) {
    if (!isMember) return null;
    if (membership.isPending) {
      return 'Chờ duyệt: ${membership.clubName ?? 'CLB'}';
    }
    if (!membership.isActive) {
      return 'Chưa vào CLB';
    }
    return null;
  }

  List<_MenuSection> _sectionsForRole({
    required BuildContext context,
    required WidgetRef ref,
    required bool isGuest,
    required bool isAdmin,
    required bool isCoach,
    required bool isMember,
    required bool hasProfile,
    required bool profileLoaded,
    required MyClubMembership membership,
    required String currentRoute,
    required bool roleReady,
    required List<ClubModel> coachClubs,
    required ClubModel? selectedClub,
  }) {
    if (!isGuest && (!profileLoaded || (hasProfile && !roleReady))) {
      return [
        _MenuSection(
          title: 'Tài khoản',
          items: [
            _MenuItemData(
              label: 'Đăng xuất',
              isLogout: true,
              onTap: () => _logout(context, ref),
            ),
          ],
        ),
      ];
    }

    if (!isGuest && !hasProfile) {
      return [
        _MenuSection(
          title: 'Tài khoản',
          items: [
            _MenuItemData(
              label: 'Đăng xuất',
              isLogout: true,
              onTap: () => _logout(context, ref),
            ),
          ],
        ),
      ];
    }

    final chung = _MenuSection(
      title: 'Chung',
      items: [
        _MenuItemData(
          label: 'Lịch tập luyện',
          selected: currentRoute == '/' || currentRoute == '/guest/schedules',
          onTap: () => _go(context, '/'),
        ),
        _MenuItemData(
          label: 'Thông báo',
          selected: currentRoute == '/announcements',
          onTap: () => _go(context, '/announcements'),
        ),
      ],
    );

    if (isGuest) {
      return [
        chung,
        _MenuSection(
          title: 'Tài khoản',
          items: [
            _MenuItemData(
              label: 'Đăng nhập / Đăng ký',
              selected: currentRoute == '/login' || currentRoute == '/signup',
              onTap: () => _go(context, '/login', push: true),
            ),
          ],
        ),
      ];
    }

    final account = _MenuSection(
      title: 'Tài khoản',
      items: [
        _MenuItemData(
          label: 'Thông tin cá nhân',
          selected: currentRoute == '/profile',
          onTap: () => _go(context, '/profile', push: true),
        ),
        _MenuItemData(
          label: 'Đăng xuất',
          isLogout: true,
          onTap: () => _logout(context, ref),
        ),
      ],
    );

    if (isMember) {
      final clubItems = <_MenuItemData>[
        if (!membership.hasRecord)
          _MenuItemData(
            label: 'Đăng ký vào CLB',
            selected: currentRoute == '/club/join',
            onTap: () => _go(context, '/club/join', push: true),
          ),
        if (membership.isActive)
          _MenuItemData(
            label: 'Nhóm của tôi',
            selected: currentRoute == '/groups/pick',
            onTap: () => _go(context, '/groups/pick', push: true),
          ),
      ];
      return [
        chung,
        if (clubItems.isNotEmpty)
          _MenuSection(title: 'Câu lạc bộ', items: clubItems),
        account,
      ];
    }

    if (isCoach) {
      return [
        chung,
        _MenuSection(
          title: 'Câu lạc bộ',
          items: [
            if (coachClubs.length >= 2)
              _MenuItemData(
                label:
                    'CLB đang chọn: ${selectedClub?.name ?? coachClubs.first.name}',
                onTap: () => _pickCoachClub(context, ref, coachClubs),
              ),
            _MenuItemData(
              label: 'Nhóm của tôi',
              selected: currentRoute == '/groups/pick',
              onTap: () => _go(context, '/groups/pick', push: true),
            ),
          ],
        ),
        _MenuSection(
          title: 'Quản lý',
          items: [
            _MenuItemData(
              label: 'Quản lý nhóm',
              selected: currentRoute == '/coach/groups',
              onTap: () => _go(context, '/coach/groups', push: true),
            ),
            _MenuItemData(
              label: 'Thành viên CLB',
              selected: currentRoute == '/coach/members',
              onTap: () => _go(context, '/coach/members', push: true),
            ),
            _MenuItemData(
              label: 'Danh sách đăng ký',
              selected: currentRoute == '/coach/registrations',
              onTap: () => _go(context, '/coach/registrations', push: true),
            ),
          ],
        ),
        account,
      ];
    }

    // Admin
    return [
      chung,
      _MenuSection(
        title: 'Câu lạc bộ',
        items: [
          _MenuItemData(
            label: 'Đăng ký thành viên',
            selected: currentRoute == '/register',
            onTap: () => _go(context, '/register', push: true),
          ),
          _MenuItemData(
            label: 'Nhóm của tôi',
            selected: currentRoute == '/groups/pick',
            onTap: () => _go(context, '/groups/pick', push: true),
          ),
        ],
      ),
      _MenuSection(
        title: 'Quản trị',
        items: [
          _MenuItemData(
            label: 'Quản lý CLB',
            selected: currentRoute == '/admin/clubs',
            onTap: () => _go(context, '/admin/clubs', push: true),
          ),
          _MenuItemData(
            label: 'Quản lý nhóm',
            selected: currentRoute == '/admin/groups',
            onTap: () => _go(context, '/admin/groups', push: true),
          ),
          _MenuItemData(
            label: 'Thành viên CLB',
            selected: currentRoute == '/admin/club-members',
            onTap: () => _go(context, '/admin/club-members', push: true),
          ),
          _MenuItemData(
            label: 'Danh sách đăng ký',
            selected: currentRoute == '/admin/registrations',
            onTap: () => _go(context, '/admin/registrations', push: true),
          ),
        ],
      ),
      account,
    ];
  }
}

class _MenuSection {
  final String title;
  final List<_MenuItemData> items;
  const _MenuSection({required this.title, required this.items});
}

class _MenuItemData {
  final String label;
  final bool selected;
  final bool isLogout;
  final VoidCallback onTap;

  const _MenuItemData({
    required this.label,
    required this.onTap,
    this.selected = false,
    this.isLogout = false,
  });
}

class _LibraryTile extends StatelessWidget {
  const _LibraryTile();

  void _open(BuildContext context) {
    Navigator.of(context).pop();
    openThuVienNho();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Thư Viện Nhỏ Việt Nhật',
      excludeSemantics: true,
      onTap: () => _open(context),
      child: Material(
        color: kDrawerBackground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(4),
          side: const BorderSide(color: kDrawerLibraryBorder),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(4),
          onTap: () => _open(context),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: 96,
              maxWidth: 96,
              minHeight: 84,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(4, 9, 4, 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: Image.asset(
                      'assets/images/thu_vien_nho.png',
                      width: 38,
                      height: 38,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.menu_book_outlined,
                        size: 38,
                        color: kDrawerAccent,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Thư viện\nViệt Nhật',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.25,
                      color: kDrawerText,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 5, 12, 4),
      decoration: const BoxDecoration(
        color: kDrawerBackground,
        border: Border(
          bottom: BorderSide(color: kDrawerDivider),
        ),
      ),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: kDrawerMuted,
        ),
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  final _MenuItemData item;

  const _MenuRow({required this.item});

  @override
  Widget build(BuildContext context) {
    final color = item.isLogout ? kDrawerLogout : kDrawerText;

    return Semantics(
      selected: item.selected,
      child: Material(
        color: kDrawerBackground,
        child: InkWell(
          onTap: item.onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 50),
            padding: const EdgeInsets.fromLTRB(12, 0, 16, 0),
            decoration: BoxDecoration(
              border: item.isLogout
                  ? null
                  : const Border(
                      bottom: BorderSide(color: kDrawerDivider),
                    ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w400,
                      letterSpacing: 0,
                      color: color,
                    ),
                  ),
                ),
                if (!item.isLogout)
                  const Icon(
                    Icons.chevron_right,
                    color: kDrawerChevron,
                    weight: 300,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
