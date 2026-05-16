import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/auth_provider.dart';
import '../../features/groups/group_provider.dart';

class AppDrawer extends ConsumerWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isGuest = ref.watch(isGuestProvider);
    final isCoach = ref.watch(isCoachProvider);
    final isMember = ref.watch(isMemberProvider);
    final profile = ref.watch(userProfileProvider).valueOrNull;
    final selectedIds = ref.watch(selectedGroupIdsProvider);
    final currentRoute = GoRouterState.of(context).uri.path;

    // ── Guest sidebar ─────────────────────────────────────────────────────────
    if (isGuest) {
      return Drawer(
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DrawerHeader(
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    const Icon(Icons.sports_martial_arts,
                        size: 40, color: Colors.white),
                    const SizedBox(height: 8),
                    Text('CLB Karate',
                        style: Theme.of(context)
                            .textTheme
                            .titleLarge
                            ?.copyWith(color: Colors.white)),
                    Text('Xem lịch và đăng ký thành viên',
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: Colors.white70)),
                  ],
                ),
              ),
              _DrawerItem(
                icon: Icons.calendar_month,
                label: 'Lịch tập luyện',
                selected: currentRoute == '/guest/schedules',
                onTap: () {
                  context.go('/guest/schedules');
                  Navigator.of(context).pop();
                },
              ),
              _DrawerItem(
                icon: Icons.how_to_reg,
                label: 'Đăng kí thành viên',
                selected: currentRoute == '/guest/register',
                onTap: () {
                  context.push('/guest/register');
                  Navigator.of(context).pop();
                },
              ),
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
      final clubName = profile?['clubName'] as String? ?? 'Câu lạc bộ';
      return Drawer(
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DrawerHeader(
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    const Icon(Icons.sports_martial_arts,
                        size: 40, color: Colors.white),
                    const SizedBox(height: 8),
                    Text(clubName,
                        style: Theme.of(context)
                            .textTheme
                            .titleLarge
                            ?.copyWith(color: Colors.white)),
                    if (selectedIds.isNotEmpty)
                      Text('${selectedIds.length} nhóm đã chọn',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: Colors.white70)),
                  ],
                ),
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
                onTap: () {
                  Navigator.of(context).pop();
                  ref.read(authRepositoryProvider).signOut();
                },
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
              DrawerHeader(
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    const Icon(Icons.sports_martial_arts,
                        size: 40, color: Colors.white),
                    const SizedBox(height: 8),
                    Text(clubName,
                        style: Theme.of(context)
                            .textTheme
                            .titleLarge
                            ?.copyWith(color: Colors.white)),
                    Text('Huấn luyện viên',
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: Colors.white70)),
                  ],
                ),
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
                onTap: () {
                  Navigator.of(context).pop();
                  ref.read(authRepositoryProvider).signOut();
                },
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
            DrawerHeader(
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  const Icon(Icons.sports_martial_arts,
                      size: 40, color: Colors.white),
                  const SizedBox(height: 8),
                  Text('CLB App',
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge
                          ?.copyWith(color: Colors.white)),
                  if (selectedIds.isNotEmpty)
                    Text('${selectedIds.length} nhóm đã chọn',
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: Colors.white70)),
                ],
              ),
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
              onTap: () {
                Navigator.of(context).pop();
                ref.read(authRepositoryProvider).signOut();
              },
            ),
          ],
        ),
      ),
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
