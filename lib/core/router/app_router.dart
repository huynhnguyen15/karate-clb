import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/announcements/announcement_form_screen.dart';
import '../../features/announcements/announcement_model.dart';
import '../../features/announcements/announcement_screen.dart';
import '../../features/auth/account_deletion.dart';
import '../../features/auth/auth_provider.dart';
import '../../features/auth/coach_profile_bootstrap.dart';
import '../../features/auth/logged_out_screen.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/onboarding_screen.dart';
import '../../features/auth/profile_screen.dart';
import '../../features/auth/signup_screen.dart';
import '../../features/clubs/admin_club_detail_screen.dart';
import '../../features/clubs/admin_club_member_screen.dart';
import '../../features/clubs/admin_club_screen.dart';
import '../../features/clubs/club_join_screen.dart';
import '../../features/clubs/club_provider.dart';
import '../../features/clubs/coach_invite_screen.dart';
import '../../features/coach/coach_group_screen.dart';
import '../../features/coach/coach_member_screen.dart';
import '../../features/coach/coach_registration_screen.dart';
import '../../features/groups/admin_group_screen.dart';
import '../../features/registration/admin_registration_screen.dart';
import '../../features/registration/register_screen.dart';
import '../../features/groups/group_picker_screen.dart';
import '../../features/schedule/calendar_screen.dart';
import '../../features/schedule/session_form_screen.dart';
import '../../features/schedule/session_model.dart';
import '../../shared/widgets/app_shell.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final refresh = _RouterRefresh();
  ref.listen(authStateProvider, (_, __) => refresh.ping());
  ref.listen(userProfileProvider, (_, __) => refresh.ping());
  ref.listen(clubsStreamProvider, (_, __) => refresh.ping());
  ref.listen(userRoleProvider, (_, __) => refresh.ping());
  ref.listen(coachBootstrapPendingProvider, (_, __) => refresh.ping());
  ref.listen(accountDeletionInProgressProvider, (_, __) => refresh.ping());
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: '/',
    refreshListenable: refresh,
    redirect: (context, state) {
      final authAsync = ref.read(authStateProvider);
      // Auth chưa sẵn sàng: giữ nguyên route, không đẩy lung tung.
      if (authAsync.isLoading && !authAsync.hasValue) return null;

      final user = authAsync.valueOrNull;
      final loc = state.matchedLocation;
      final deletionRedirect = redirectDuringAccountDeletion(
        deletionInProgress: ref.read(accountDeletionInProgressProvider),
        signedIn: user != null,
        location: loc,
      );
      if (deletionRedirect != null) return deletionRedirect;
      if (ref.read(accountDeletionInProgressProvider) && user != null) {
        return null;
      }

      if (user == null) {
        if (loc == '/onboarding' || loc == '/club/join' || loc == '/profile') {
          return '/login';
        }
        return null;
      }

      // Giữ /logged-out cả khi authStateProvider còn user cũ sau signOut
      // (kể cả tài khoản chưa có hồ sơ trên /onboarding).
      if (loc == '/logged-out') return null;

      final profileAsync = ref.read(userProfileProvider);
      // Profile đang load hoặc lỗi (phiên cũ / permission-denied): giữ route.
      if (profileAsync.hasError) return null;
      if (!profileAsync.hasValue) return null;

      final hasProfile = profileAsync.valueOrNull != null;
      if (!hasProfile) {
        if (ref.read(coachBootstrapPendingProvider)) return null;
        if (loc == '/onboarding' || loc == '/coach-invite') return null;
        return '/onboarding';
      }

      // Role chưa sẵn sàng (đang tải CLB HLV): giữ route, không nháy redirect.
      if (!ref.read(roleReadyProvider)) return null;

      if (loc == '/onboarding' || loc == '/login' || loc == '/signup') {
        return '/';
      }
      if (loc == '/club/join' && ref.read(userRoleProvider) != 'member_user') {
        return '/';
      }
      return null;
    },
    routes: [
      ShellRoute(
        builder: (context, state, child) => AppFrame(child: child),
        routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AppShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/',
                builder: (context, state) => const CalendarScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/announcements',
                builder: (context, state) => const AnnouncementScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (context, state) => const ProfileScreen(),
              ),
              GoRoute(
                path: '/login',
                builder: (context, state) => const LoginScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/signup',
        builder: (context, state) => const SignupScreen(),
      ),
      GoRoute(
        path: '/logged-out',
        builder: (context, state) => const LoggedOutScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/club/join',
        builder: (context, state) => const ClubJoinScreen(),
      ),
      GoRoute(
        path: '/coach-invite',
        builder: (context, state) => CoachInviteScreen(
          clubId: state.uri.queryParameters['clubId'] ?? '',
          email: state.uri.queryParameters['email'] ?? '',
        ),
      ),
      GoRoute(
        path: '/announcements/new',
        builder: (context, state) => const AnnouncementFormScreen(),
      ),
      GoRoute(
        path: '/announcements/edit',
        builder: (context, state) {
          final announcement = state.extra as AnnouncementModel;
          return AnnouncementFormScreen(announcement: announcement);
        },
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/guest/schedules',
        redirect: (context, state) => '/',
      ),
      GoRoute(
        path: '/guest/register',
        redirect: (context, state) => '/signup',
      ),
      GoRoute(
        path: '/groups/pick',
        builder: (context, state) => const GroupPickerScreen(),
      ),
      // Admin routes
      GoRoute(
        path: '/admin/clubs',
        builder: (context, state) => const AdminClubScreen(),
      ),
      GoRoute(
        path: '/admin/clubs/:id',
        builder: (context, state) => AdminClubDetailScreen(
          clubId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: '/admin/groups',
        builder: (context, state) => const AdminGroupScreen(),
      ),
      GoRoute(
        path: '/admin/club-members',
        builder: (context, state) => const AdminClubMemberScreen(),
      ),
      GoRoute(
        path: '/admin/registrations',
        builder: (context, state) => const AdminRegistrationScreen(),
      ),
      // Coach routes
      GoRoute(
        path: '/coach/groups',
        builder: (context, state) => const CoachGroupScreen(),
      ),
      GoRoute(
        path: '/coach/members',
        builder: (context, state) => const CoachMemberScreen(),
      ),
      GoRoute(
        path: '/coach/registrations',
        builder: (context, state) => const CoachRegistrationScreen(),
      ),
      GoRoute(
        path: '/session/new',
        builder: (context, state) {
          final date = state.extra as DateTime?;
          return SessionFormScreen(initialDate: date);
        },
      ),
      GoRoute(
        path: '/session/edit',
        builder: (context, state) {
          final session = state.extra as SessionModel;
          return SessionFormScreen(session: session);
        },
      ),
      GoRoute(
        path: '/session/copy',
        builder: (context, state) {
          final session = state.extra as SessionModel;
          return SessionFormScreen(session: session, copying: true);
        },
      ),
        ],
      ),
    ],
  );
});

class _RouterRefresh extends ChangeNotifier {
  void ping() => notifyListeners();
}
