import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/auth_provider.dart';
import '../../features/clubs/club_provider.dart';
import '../../features/groups/group_provider.dart';
import '../open_library.dart';
import 'dojo_mark.dart';

class AppDrawer extends ConsumerWidget {
  const AppDrawer({super.key});

  Future<void> _logout(BuildContext context, WidgetRef ref) async {
    final router = GoRouter.of(context);
    Navigator.of(context).pop();
    await ref.read(authRepositoryProvider).signOut();
    router.go('/logged-out');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isGuest = ref.watch(isGuestProvider);
    final isAdmin = ref.watch(isAdminProvider);
    final isCoach = ref.watch(isCoachProvider);
    final isMember = ref.watch(isMemberProvider);
    final profile = ref.watch(userProfileProvider).valueOrNull;
    final selectedIds = ref.watch(selectedGroupIdsProvider);
    final membership = ref.watch(effectiveClubMembershipProvider);
    final currentRoute = GoRouterState.of(context).uri.path;

    // ── Guest sidebar ─────────────────────────────────────────────────────────
    if (isGuest) {
      return Drawer(
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _DojoDrawerHeader(
                title: 'CLB Karate',
                subtitle: 'Xem lịch và đăng ký thành viên',
              ),
              _DrawerItem(
                icon: Icons.calendar_month,
                label: 'Lịch tập luyện',
                selected: currentRoute == '/' ||
                    currentRoute == '/guest/schedules',
                onTap: () {
                  context.go('/');
                  Navigator.of(context).pop();
                },
              ),
              _DrawerItem(
                icon: Icons.notifications,
                label: 'Thông báo',
                selected: currentRoute == '/announcements',
                onTap: () {
                  context.go('/announcements');
                  Navigator.of(context).pop();
                },
              ),
              _LibraryDrawerItem(onOpened: () => Navigator.of(context).pop()),
              _DrawerItem(
                icon: Icons.login,
                label: 'Đăng nhập',
                selected: currentRoute == '/login',
                onTap: () {
                  context.push('/login');
                  Navigator.of(context).pop();
                },
              ),
            ],
          ),
        ),
      );
    }

    // ── Member sidebar ────────────────────────────────────────────────────────
    if (isMember) {
      final inClub = membership.isActive;
      final clubName = membership.clubName ??
          profile?['clubName'] as String? ??
          (profile?['fullName'] as String?) ??
          'Tài khoản';
      String? statusChip;
      if (membership.isPending) {
        statusChip = 'Chờ duyệt';
      } else if (!inClub) {
        statusChip = 'Chưa vào CLB';
      }
      return Drawer(
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _DojoDrawerHeader(
                title: inClub ? clubName : (profile?['fullName'] as String? ?? 'Tài khoản'),
                subtitle: inClub && selectedIds.isNotEmpty
                    ? '${selectedIds.length} nhóm đã chọn'
                    : (membership.isPending
                        ? 'Chờ duyệt: ${membership.clubName ?? 'CLB'}'
                        : null),
                statusChip: statusChip,
              ),
              _DrawerItem(
                icon: Icons.calendar_month,
                label: 'Lịch tập luyện',
                selected: currentRoute == '/',
                onTap: () {
                  context.go('/');
                  Navigator.of(context).pop();
                },
              ),
              _DrawerItem(
                icon: Icons.notifications,
                label: 'Thông báo',
                selected: currentRoute == '/announcements',
                onTap: () {
                  context.go('/announcements');
                  Navigator.of(context).pop();
                },
              ),
              _LibraryDrawerItem(onOpened: () => Navigator.of(context).pop()),
              if (!membership.hasRecord)
                _DrawerItem(
                  icon: Icons.how_to_reg,
                  label: 'Đăng ký vào CLB',
                  selected: currentRoute == '/club/join',
                  onTap: () {
                    context.push('/club/join');
                    Navigator.of(context).pop();
                  },
                ),
              if (inClub)
                _DrawerItem(
                  icon: Icons.group,
                  label: 'Nhóm của tôi',
                  selected: currentRoute == '/groups/pick',
                  onTap: () {
                    context.push('/groups/pick');
                    Navigator.of(context).pop();
                  },
                ),
              const Spacer(),
              const Divider(),
              _DrawerItem(
                icon: Icons.logout,
                label: 'Đăng xuất',
                selected: false,
                onTap: () => _logout(context, ref),
              ),
            ],
          ),
        ),
      );
    }

    // ── Coach sidebar ─────────────────────────────────────────────────────────
    if (isCoach) {
      final clubName = profile?['clubName'] as String? ?? 'Câu lạc bộ';
      return Drawer(
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _DojoDrawerHeader(
                title: clubName,
                subtitle: 'Huấn luyện viên',
              ),
              _DrawerItem(
                icon: Icons.calendar_month,
                label: 'Lịch tập luyện',
                selected: currentRoute == '/',
                onTap: () {
                  context.go('/');
                  Navigator.of(context).pop();
                },
              ),
              _DrawerItem(
                icon: Icons.notifications,
                label: 'Thông báo',
                selected: currentRoute == '/announcements',
                onTap: () {
                  context.go('/announcements');
                  Navigator.of(context).pop();
                },
              ),
              _LibraryDrawerItem(onOpened: () => Navigator.of(context).pop()),
              _DrawerItem(
                icon: Icons.group_work_outlined,
                label: 'Quản lý nhóm',
                selected: currentRoute == '/coach/groups',
                onTap: () {
                  context.push('/coach/groups');
                  Navigator.of(context).pop();
                },
              ),
              _DrawerItem(
                icon: Icons.people_alt_outlined,
                label: 'Thành viên CLB',
                selected: currentRoute == '/coach/members',
                onTap: () {
                  context.push('/coach/members');
                  Navigator.of(context).pop();
                },
              ),
              _DrawerItem(
                icon: Icons.assignment_ind,
                label: 'Danh sách đăng ký',
                selected: currentRoute == '/coach/registrations',
                onTap: () {
                  context.push('/coach/registrations');
                  Navigator.of(context).pop();
                },
              ),
              _DrawerItem(
                icon: Icons.group,
                label: 'Nhóm của tôi',
                selected: currentRoute == '/groups/pick',
                onTap: () {
                  context.push('/groups/pick');
                  Navigator.of(context).pop();
                },
              ),
              const Spacer(),
              const Divider(),
              _DrawerItem(
                icon: Icons.logout,
                label: 'Đăng xuất',
                selected: false,
                onTap: () => _logout(context, ref),
              ),
            ],
          ),
        ),
      );
    }

    // Authenticated nhưng chưa có hồ sơ / role: không mở menu quản trị.
    if (!isAdmin) {
      return Drawer(
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _DojoDrawerHeader(
                title: 'CLB Karate',
                subtitle: 'Hoàn tất hồ sơ để tiếp tục',
              ),
              _LibraryDrawerItem(onOpened: () => Navigator.of(context).pop()),
              const Spacer(),
              const Divider(),
              _DrawerItem(
                icon: Icons.logout,
                label: 'Đăng xuất',
                selected: false,
                onTap: () => _logout(context, ref),
              ),
            ],
          ),
        ),
      );
    }

    // ── Admin sidebar ─────────────────────────────────────────────────────────
    return Drawer(
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _DojoDrawerHeader(
              title: 'CLB App',
              subtitle: selectedIds.isNotEmpty
                  ? '${selectedIds.length} nhóm đã chọn'
                  : null,
            ),
            _DrawerItem(
              icon: Icons.calendar_month,
              label: 'Lịch tập luyện',
              selected: currentRoute == '/',
              onTap: () {
                context.go('/');
                Navigator.of(context).pop();
              },
            ),
            _DrawerItem(
              icon: Icons.notifications,
              label: 'Thông báo',
              selected: currentRoute == '/announcements',
              onTap: () {
                context.go('/announcements');
                Navigator.of(context).pop();
              },
            ),
            _LibraryDrawerItem(onOpened: () => Navigator.of(context).pop()),
            _DrawerItem(
              icon: Icons.how_to_reg,
              label: 'Đăng ký thành viên',
              selected: currentRoute == '/register',
              onTap: () {
                context.push('/register');
                Navigator.of(context).pop();
              },
            ),
            const Divider(),
            _DrawerItem(
              icon: Icons.group,
              label: 'Nhóm của tôi',
              selected: currentRoute == '/groups/pick',
              onTap: () {
                context.push('/groups/pick');
                Navigator.of(context).pop();
              },
            ),
            const Divider(),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Text('Quản trị',
                  style: Theme.of(context)
                      .textTheme
                      .labelSmall
                      ?.copyWith(color: Colors.grey)),
            ),
            _DrawerItem(
              icon: Icons.sports_martial_arts,
              label: 'Quản lý CLB',
              selected: currentRoute == '/admin/clubs',
              onTap: () {
                context.push('/admin/clubs');
                Navigator.of(context).pop();
              },
            ),
            _DrawerItem(
              icon: Icons.group_add,
              label: 'Quản lý nhóm',
              selected: currentRoute == '/admin/groups',
              onTap: () {
                context.push('/admin/groups');
                Navigator.of(context).pop();
              },
            ),
            _DrawerItem(
              icon: Icons.people_alt_outlined,
              label: 'Thành viên CLB',
              selected: currentRoute == '/admin/club-members',
              onTap: () {
                context.push('/admin/club-members');
                Navigator.of(context).pop();
              },
            ),
            _DrawerItem(
              icon: Icons.assignment_ind,
              label: 'Danh sách đăng ký',
              selected: currentRoute == '/admin/registrations',
              onTap: () {
                context.push('/admin/registrations');
                Navigator.of(context).pop();
              },
            ),
            const Spacer(),
            const Divider(),
            _DrawerItem(
              icon: Icons.logout,
              label: 'Đăng xuất',
              selected: false,
              onTap: () => _logout(context, ref),
            ),
          ],
        ),
      ),
    );
  }
}

class _LibraryDrawerItem extends StatelessWidget {
  final VoidCallback onOpened;
  const _LibraryDrawerItem({required this.onOpened});

  @override
  Widget build(BuildContext context) {
    return _DrawerItem(
      icon: Icons.menu_book_outlined,
      label: 'Thư Viện Nhỏ Việt Nhật',
      selected: false,
      onTap: () {
        onOpened();
        openThuVienNho();
      },
    );
  }
}

class _DrawerItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _DrawerItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon,
          color: selected
              ? Theme.of(context).colorScheme.primary
              : null),
      title: Text(label,
          style: TextStyle(
            fontWeight: selected ? FontWeight.bold : FontWeight.normal,
            color: selected
                ? Theme.of(context).colorScheme.primary
                : null,
          )),
      selected: selected,
      onTap: onTap,
    );
  }
}

class _DojoDrawerHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? statusChip;

  const _DojoDrawerHeader({
    required this.title,
    this.subtitle,
    this.statusChip,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DrawerHeader(
      margin: EdgeInsets.zero,
      padding: EdgeInsets.zero,
      decoration: BoxDecoration(color: theme.colorScheme.primary),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                const ExcludeSemantics(
                  child: Icon(Icons.sports_martial_arts,
                      size: 36, color: Colors.white),
                ),
                const SizedBox(height: 8),
                Text(
                  title,
                  style: theme.textTheme.titleLarge
                      ?.copyWith(color: Colors.white),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: Colors.white70),
                  ),
                if (statusChip != null) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                          color: Colors.white.withValues(alpha: 0.5)),
                    ),
                    child: Text(
                      statusChip!,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const Positioned(
            left: 16,
            right: 16,
            bottom: 10,
            height: 12,
            child: ObiStripe(),
          ),
        ],
      ),
    );
  }
}
