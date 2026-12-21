import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_tokens.dart';
import '../../features/auth/auth_provider.dart';
import '../../features/auth/sign_out.dart';
import '../../features/clubs/club_model.dart';
import '../../features/clubs/club_provider.dart';
import '../open_library.dart';
import 'app_page_header.dart';
import 'app_version_label.dart';
import 'club_logo.dart';

class AppDrawer extends ConsumerWidget {
  final bool persistent;

  const AppDrawer({super.key, this.persistent = false});

  Future<void> _logout(BuildContext context, WidgetRef ref) async {
    final router = GoRouter.of(context);
    if (!persistent) Navigator.of(context).pop();
    await signOutAndShowLoggedOut(ref: ref, router: router);
  }

  void _go(BuildContext context, String route, {bool push = false}) {
    if (push) {
      context.push(route);
    } else {
      context.go(route);
    }
    if (!persistent) Navigator.of(context).pop();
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
    final clubName = _headerClubName(
      isCoach: isCoach,
      isMember: isMember,
      selectedClub: selectedClub,
      membership: membership,
      profile: profile,
    );
    final statusChip = _statusChipForMember(
      isMember: isMember,
      membership: membership,
    );
    final pendingCount = _pendingRegistrationCount(
      ref,
      isAdmin: isAdmin,
      isCoach: isCoach,
      coachClubId: selectedClub?.id,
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
      pendingCount: pendingCount,
    );

    final screenWidth = MediaQuery.sizeOf(context).width;
    final drawerWidth = persistent
        ? AppTokens.persistentDrawerWidth
        : (screenWidth < AppTokens.drawerWidth
            ? screenWidth
            : AppTokens.drawerWidth);

    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _DrawerHeader(
          clubName: clubName,
          statusChip: statusChip,
          showClose: !persistent,
          coachClubs: coachClubs,
          selectedClub: selectedClub,
          onPickClub: coachClubs.length >= 2
              ? () => _pickCoachClub(context, ref, coachClubs)
              : null,
          onClose: () => Navigator.of(context).pop(),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.only(bottom: 8),
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(14, 14, 14, 4),
                child: _LibraryTile(),
              ),
              for (final section in sections) ...[
                _SectionHeader(title: section.title),
                for (final item in section.items) _MenuRow(item: item),
              ],
            ],
          ),
        ),
        _DrawerFooter(
          showLogout: !isGuest && profileLoaded,
          onLogout: () => _logout(context, ref),
        ),
      ],
    );

    if (persistent) {
      return Material(
        color: AppTokens.paper,
        child: SizedBox(
          width: drawerWidth,
          child: SafeArea(child: body),
        ),
      );
    }

    return Drawer(
      width: drawerWidth,
      backgroundColor: AppTokens.paper,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(right: Radius.circular(24)),
      ),
      child: SafeArea(child: body),
    );
  }

  int _pendingRegistrationCount(
    WidgetRef ref, {
    required bool isAdmin,
    required bool isCoach,
    required String? coachClubId,
  }) {
    if (isAdmin) {
      final members =
          ref.watch(allClubMembersStreamProvider).valueOrNull ?? const [];
      return members.where((m) => m.status == 'pending').length;
    }
    if (isCoach) {
      final clubId = coachClubId ?? '';
      if (clubId.isEmpty) return 0;
      final members =
          ref.watch(clubMembersStreamProvider(clubId)).valueOrNull ?? const [];
      return members.where((m) => m.status == 'pending').length;
    }
    return 0;
  }

  String? _headerClubName({
    required bool isCoach,
    required bool isMember,
    required ClubModel? selectedClub,
    required MyClubMembership membership,
    required Map<String, dynamic>? profile,
  }) {
    if (isCoach) return selectedClub?.name;
    if (isMember && membership.isActive) {
      return membership.clubName ?? profile?['clubName'] as String?;
    }
    return profile?['clubName'] as String?;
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
    required int pendingCount,
  }) {
    if (!isGuest && (!profileLoaded || (hasProfile && !roleReady))) {
      return const [];
    }

    if (!isGuest && !hasProfile) {
      return const [];
    }

    final chung = _MenuSection(
      title: 'Câu lạc bộ',
      items: [
        _MenuItemData(
          icon: Icons.calendar_month_outlined,
          label: 'Lịch tập',
          selected: currentRoute == '/' || currentRoute == '/guest/schedules',
          onTap: () => _go(context, '/'),
        ),
        _MenuItemData(
          icon: Icons.notifications_outlined,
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
              icon: Icons.login,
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
          icon: Icons.person_outline,
          label: 'Thông tin cá nhân',
          selected: currentRoute == '/profile',
          onTap: () => _go(context, '/profile', push: true),
        ),
      ],
    );

    if (isMember) {
      final clubItems = <_MenuItemData>[
        ...chung.items,
        if (!membership.hasRecord)
          _MenuItemData(
            icon: Icons.group_add_outlined,
            label: 'Đăng ký vào CLB',
            selected: currentRoute == '/club/join',
            onTap: () => _go(context, '/club/join', push: true),
          ),
        if (membership.isActive)
          _MenuItemData(
            icon: Icons.groups_outlined,
            label: 'Nhóm của tôi',
            selected: currentRoute == '/groups/pick',
            onTap: () => _go(context, '/groups/pick', push: true),
          ),
      ];
      return [
        _MenuSection(title: 'Câu lạc bộ', items: clubItems),
        account,
      ];
    }

    if (isCoach) {
      return [
        _MenuSection(
          title: 'Câu lạc bộ',
          items: [
            ...chung.items,
            _MenuItemData(
              icon: Icons.groups_outlined,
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
              icon: Icons.how_to_reg_outlined,
              label: 'Duyệt đăng ký',
              selected: currentRoute == '/coach/registrations',
              badgeCount: pendingCount,
              onTap: () => _go(context, '/coach/registrations', push: true),
            ),
            _MenuItemData(
              icon: Icons.people_outline,
              label: 'Thành viên',
              selected: currentRoute == '/coach/members',
              onTap: () => _go(context, '/coach/members', push: true),
            ),
            _MenuItemData(
              icon: Icons.flag_outlined,
              label: 'Nhóm tập',
              selected: currentRoute == '/coach/groups',
              onTap: () => _go(context, '/coach/groups', push: true),
            ),
          ],
        ),
        account,
      ];
    }

    return [
      _MenuSection(
        title: 'Câu lạc bộ',
        items: [
          ...chung.items,
          _MenuItemData(
            icon: Icons.person_add_alt_1_outlined,
            label: 'Đăng ký thành viên',
            selected: currentRoute == '/register',
            onTap: () => _go(context, '/register', push: true),
          ),
          _MenuItemData(
            icon: Icons.groups_outlined,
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
            icon: Icons.apartment_outlined,
            label: 'Quản lý CLB',
            selected: currentRoute == '/admin/clubs',
            onTap: () => _go(context, '/admin/clubs', push: true),
          ),
          _MenuItemData(
            icon: Icons.flag_outlined,
            label: 'Quản lý nhóm',
            selected: currentRoute == '/admin/groups',
            onTap: () => _go(context, '/admin/groups', push: true),
          ),
          _MenuItemData(
            icon: Icons.people_outline,
            label: 'Thành viên CLB',
            selected: currentRoute == '/admin/club-members',
            onTap: () => _go(context, '/admin/club-members', push: true),
          ),
          _MenuItemData(
            icon: Icons.how_to_reg_outlined,
            label: 'Duyệt đăng ký',
            selected: currentRoute == '/admin/registrations',
            badgeCount: pendingCount,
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
  final IconData icon;
  final String label;
  final bool selected;
  final int badgeCount;
  final VoidCallback onTap;

  const _MenuItemData({
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
    this.badgeCount = 0,
  });
}

class _DrawerHeader extends StatelessWidget {
  final String? clubName;
  final String? statusChip;
  final bool showClose;
  final List<ClubModel> coachClubs;
  final ClubModel? selectedClub;
  final VoidCallback? onPickClub;
  final VoidCallback onClose;

  const _DrawerHeader({
    required this.clubName,
    required this.statusChip,
    required this.showClose,
    required this.coachClubs,
    required this.selectedClub,
    required this.onPickClub,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final subtitle = (clubName != null && clubName!.trim().isNotEmpty)
        ? clubName!
        : 'Karatedo Akabane';

    return ClipRect(
      child: ColoredBox(
        color: AppTokens.ink,
        child: Stack(
          children: [
            Positioned(
              right: -26,
              top: -26,
              child: Container(
                width: 110,
                height: 110,
                decoration: const BoxDecoration(
                  color: AppTokens.primary,
                  shape: BoxShape.circle,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 4, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: kIsWeb
                            ? const Align(
                                alignment: Alignment.centerLeft,
                                child: ClubLogo(height: 56),
                              )
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'KAVIJA',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: AppTokens.onPrimary,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                  Text(
                                    subtitle,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: AppTokens.onPrimary
                                          .withValues(alpha: 0.7),
                                      fontWeight: FontWeight.w500,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                      if (showClose)
                        IconButton(
                          tooltip: 'Đóng menu',
                          onPressed: onClose,
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: AppTokens.minTap,
                            minHeight: AppTokens.minTap,
                          ),
                          icon: const Icon(
                            Icons.close,
                            color: AppTokens.onPrimary,
                          ),
                        ),
                    ],
                  ),
                  if (statusChip != null) ...[
                    const SizedBox(height: 10),
                    AppStatusChip(label: statusChip!),
                  ],
                  if (onPickClub != null) ...[
                    const SizedBox(height: 14),
                    Material(
                      color: AppTokens.onPrimary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                      child: InkWell(
                        onTap: onPickClub,
                        borderRadius: BorderRadius.circular(12),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            minHeight: AppTokens.minTap,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 9,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'CLB: ${selectedClub?.name ?? coachClubs.first.name}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: AppTokens.onPrimary,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                                const Flexible(
                                  child: Text(
                                    'Đổi',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: AppTokens.onPrimary,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const Icon(
                                  Icons.expand_more,
                                  color: AppTokens.onPrimary,
                                  size: 18,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LibraryTile extends StatelessWidget {
  const _LibraryTile();

  void _open(BuildContext context) {
    final scaffold = Scaffold.maybeOf(context);
    if (scaffold?.isDrawerOpen ?? false) {
      Navigator.of(context).pop();
    }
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
        color: AppTokens.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(
            color: AppTokens.line,
            width: AppTokens.fieldBorderWidth,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => _open(context),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppTokens.minTap),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: AppTokens.redSoft,
                      borderRadius:
                          BorderRadius.circular(AppTokens.radiusIconBox),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Image.asset(
                      'assets/images/thu_vien_nho.png',
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.menu_book_outlined,
                        size: 18,
                        color: AppTokens.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Thư viện nhỏ Việt Nhật',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppTokens.ink,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.open_in_new,
                    size: 16,
                    color: AppTokens.muted,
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
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 6),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: AppTokens.muted,
          letterSpacing: 0.8,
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
    final selected = item.selected;
    final color = selected ? AppTokens.primary : AppTokens.ink;

    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: AppTokens.paper,
        child: InkWell(
          onTap: item.onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppTokens.minTap),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              child: Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: selected ? AppTokens.primary : AppTokens.card,
                      borderRadius:
                          BorderRadius.circular(AppTokens.radiusIconBox),
                      border: Border.all(
                        color: selected ? AppTokens.primary : AppTokens.line,
                      ),
                    ),
                    child: Icon(
                      item.icon,
                      size: 16,
                      color: selected ? AppTokens.onPrimary : AppTokens.ink,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      item.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w500,
                        color: color,
                      ),
                    ),
                  ),
                  if (item.badgeCount > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppTokens.primary,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '${item.badgeCount}',
                        style: const TextStyle(
                          color: AppTokens.onPrimary,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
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

class _DrawerFooter extends StatelessWidget {
  final bool showLogout;
  final VoidCallback onLogout;

  const _DrawerFooter({
    required this.showLogout,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppTokens.line)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
        child: Row(
          children: [
            if (showLogout)
              Flexible(
                child: TextButton(
                  onPressed: onLogout,
                  child: const Text(
                    'Đăng xuất',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppTokens.primary,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ),
              )
            else
              const SizedBox.shrink(),
            const Spacer(),
            const Flexible(
              child: AppVersionLabel(
                color: AppTokens.muted,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
