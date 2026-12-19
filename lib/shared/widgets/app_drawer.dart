import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/auth_provider.dart';
import '../../features/auth/sign_out.dart';
import '../../features/clubs/club_provider.dart';
import '../../features/groups/group_provider.dart';
import '../open_library.dart';
import 'app_page_header.dart';
import 'app_version_label.dart';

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
    final selectedIds = ref.watch(selectedGroupIdsProvider);
    final membership = ref.watch(effectiveClubMembershipProvider);
    final currentRoute = GoRouterState.of(context).uri.path;
    final profileLoaded = profileAsync.hasValue;
    final hasProfile = profile != null;

    final header = _headerForRole(
      isGuest: isGuest,
      isAdmin: isAdmin,
      isCoach: isCoach,
      isMember: isMember,
      hasProfile: hasProfile,
      profileLoaded: profileLoaded,
      profile: profile,
      membership: membership,
      selectedCount: selectedIds.length,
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
    );

    return Drawer(
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppPageHeader(
              title: header.title,
              subtitle: header.subtitle,
              statusChip: header.statusChip,
              closeTooltip: 'Đóng menu',
              onClose: () => Navigator.of(context).pop(),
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
                    for (var i = 0; i < sections[s].items.length; i++)
                      _MenuRow(
                        item: sections[s].items[i],
                        showDivider: !(s == sections.length - 1 &&
                            i == sections[s].items.length - 1),
                      ),
                  ],
                ],
              ),
            ),
            const AppVersionLabel(),
          ],
        ),
      ),
    );
  }

  _DrawerHeaderData _headerForRole({
    required bool isGuest,
    required bool isAdmin,
    required bool isCoach,
    required bool isMember,
    required bool hasProfile,
    required bool profileLoaded,
    required Map<String, dynamic>? profile,
    required MyClubMembership membership,
    required int selectedCount,
  }) {
    if (isGuest) {
      return const _DrawerHeaderData(
        title: 'KaFINIT',
        subtitle: 'Xem lịch và thông báo',
      );
    }
    if (!profileLoaded) {
      return const _DrawerHeaderData(title: 'KaFINIT');
    }
    if (!hasProfile) {
      return const _DrawerHeaderData(
        title: 'KaFINIT',
        subtitle: 'Hoàn tất hồ sơ để tiếp tục',
      );
    }
    if (isAdmin) {
      final groups = selectedCount > 0 ? ' · $selectedCount nhóm đã chọn' : '';
      return _DrawerHeaderData(
        title: 'KaFINIT',
        subtitle: 'Quản trị viên$groups',
      );
    }
    if (isCoach) {
      return _DrawerHeaderData(
        title: _clubTitle(profile?['clubName'] as String?),
        subtitle: 'Huấn luyện viên',
      );
    }
    if (isMember) {
      if (membership.isPending) {
        return _DrawerHeaderData(
          title: 'KaFINIT',
          statusChip: 'Chờ duyệt: ${membership.clubName ?? 'CLB'}',
        );
      }
      if (!membership.isActive) {
        return const _DrawerHeaderData(
          title: 'KaFINIT',
          statusChip: 'Chưa vào CLB',
        );
      }
      final clubName = membership.clubName ?? profile?['clubName'] as String?;
      return _DrawerHeaderData(
        title: _clubTitle(clubName),
        subtitle: '$selectedCount nhóm đã chọn',
      );
    }
    return const _DrawerHeaderData(title: 'KaFINIT');
  }

  String _clubTitle(String? clubName) {
    final name = clubName?.trim() ?? '';
    return name.isEmpty ? 'KaFINIT' : name;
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
  }) {
    if (!isGuest && !profileLoaded) {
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

class _DrawerHeaderData {
  final String title;
  final String? subtitle;
  final String? statusChip;

  const _DrawerHeaderData({
    required this.title,
    this.subtitle,
    this.statusChip,
  });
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
    final colorScheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: 'Thư Viện Nhỏ Việt Nhật',
      excludeSemantics: true,
      onTap: () => _open(context),
      child: Material(
        color: colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
          side: BorderSide(color: colorScheme.outlineVariant),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(6),
          onTap: () => _open(context),
          child: SizedBox(
            width: 92,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(4, 9, 4, 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.asset(
                      'assets/images/thu_vien_nho.png',
                      width: 48,
                      height: 48,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Icon(
                        Icons.menu_book_outlined,
                        size: 48,
                        color: colorScheme.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Thư viện\nViệt Nhật',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          height: 1.25,
                          color: colorScheme.onSurface,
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
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 5),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        border: Border(
          bottom: BorderSide(color: colorScheme.outlineVariant),
        ),
      ),
      child: Text(
        title,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  final _MenuItemData item;
  final bool showDivider;

  const _MenuRow({required this.item, required this.showDivider});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final color = item.isLogout
        ? colorScheme.error
        : (item.selected ? colorScheme.primary : colorScheme.onSurface);

    return Material(
      color: item.selected
          ? colorScheme.primaryContainer.withValues(alpha: 0.45)
          : colorScheme.surface,
      child: InkWell(
        onTap: item.onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            border: showDivider
                ? Border(
                    bottom: BorderSide(color: colorScheme.outlineVariant),
                  )
                : null,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: color,
                    fontWeight:
                        item.selected ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
              ),
              if (!item.isLogout)
                Icon(
                  Icons.chevron_right,
                  color: item.selected
                      ? colorScheme.primary
                      : colorScheme.onSurfaceVariant,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
