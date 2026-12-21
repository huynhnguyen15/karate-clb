import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_tokens.dart';
import '../../features/auth/auth_provider.dart';

/// Khung điện thoại: nội dung + thanh tab Lịch / Thông báo / Tôi hoặc Đăng nhập.
class AppShell extends ConsumerWidget {
  final StatefulNavigationShell navigationShell;

  const AppShell({super.key, required this.navigationShell});

  int _indexForPath(String path) {
    if (path == '/announcements') return 1;
    if (path == '/profile' || path == '/login') return 2;
    return 0;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isGuest = ref.watch(isGuestProvider);
    final path = GoRouterState.of(context).uri.path;
    final selectedIndex = _indexForPath(path);

    return Scaffold(
      backgroundColor: AppTokens.paper,
      body: navigationShell,
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppTokens.card,
          border: Border(top: BorderSide(color: AppTokens.line)),
        ),
        child: NavigationBar(
          selectedIndex: selectedIndex,
          onDestinationSelected: (index) {
            switch (index) {
              case 0:
                context.go('/');
              case 1:
                context.go('/announcements');
              case 2:
                context.go(isGuest ? '/login' : '/profile');
            }
          },
          destinations: [
            const NavigationDestination(
              icon: Icon(Icons.calendar_month_outlined),
              selectedIcon: Icon(Icons.calendar_month_outlined),
              label: 'Lịch',
            ),
            const NavigationDestination(
              icon: Icon(Icons.notifications_outlined),
              selectedIcon: Icon(Icons.notifications_outlined),
              label: 'Thông báo',
            ),
            NavigationDestination(
              icon: Icon(
                isGuest ? Icons.login : Icons.person_outline,
              ),
              selectedIcon: Icon(
                isGuest ? Icons.login : Icons.person_outline,
              ),
              label: isGuest ? 'Đăng nhập' : 'Tôi',
            ),
          ],
        ),
      ),
    );
  }
}

/// HLV và admin giữ menu trái để vào mục quản lý. Thành viên và khách dùng tab.
bool showManagementDrawer({
  required bool isAdmin,
  required bool isCoach,
}) =>
    isAdmin || isCoach;
