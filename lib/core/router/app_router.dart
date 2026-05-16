import 'package:go_router/go_router.dart';

import '../../features/announcements/announcement_form_screen.dart';
import '../../features/announcements/announcement_model.dart';
import '../../features/announcements/announcement_screen.dart';
import '../../features/auth/login_screen.dart';
import '../../features/clubs/admin_club_member_screen.dart';
import '../../features/clubs/admin_club_screen.dart';
import '../../features/coach/coach_group_screen.dart';
import '../../features/coach/coach_member_screen.dart';
import '../../features/coach/coach_registration_screen.dart';
import '../../features/groups/admin_group_screen.dart';
import '../../features/guest/guest_register_screen.dart';
import '../../features/guest/guest_schedule_screen.dart';
import '../../features/registration/admin_registration_screen.dart';
import '../../features/registration/register_screen.dart';
import '../../features/groups/group_picker_screen.dart';
import '../../features/schedule/calendar_screen.dart';
import '../../features/schedule/session_form_screen.dart';
import '../../features/schedule/session_model.dart';

final appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => const CalendarScreen(),
    ),
    GoRoute(
      path: '/login',
      builder: (context, state) => const LoginScreen(),
    ),
    GoRoute(
      path: '/announcements',
      builder: (context, state) => const AnnouncementScreen(),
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
      builder: (context, state) => const GuestScheduleScreen(),
    ),
    GoRoute(
      path: '/guest/register',
      builder: (context, state) => const GuestRegisterScreen(),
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
  ],
);
