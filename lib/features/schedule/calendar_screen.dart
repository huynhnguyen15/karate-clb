import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_tokens.dart';
import '../announcements/announcement_provider.dart';
import '../auth/auth_provider.dart';
import '../clubs/club_model.dart';
import '../clubs/club_provider.dart';
import '../clubs/coach_invite_banner.dart';
import 'schedule_provider.dart';
import 'session_detail_sheet.dart';
import 'session_model.dart';
import '../../shared/open_library.dart';
import '../../shared/widgets/app_drawer.dart';
import '../../shared/widgets/app_shell.dart';
import '../../shared/widgets/loading_widget.dart';
import '../../shared/widgets/stream_error_view.dart';

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  late DateTime _focusedDay;
  late DateTime _selectedDay;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _focusedDay = now;
    _selectedDay = now;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(selectedDayProvider.notifier).state = sessionDayKey(now);
    });
  }

  void _shiftMonth(int delta) {
    setState(() {
      _focusedDay = DateTime(_focusedDay.year, _focusedDay.month + delta);
    });
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = ref.watch(isAdminProvider);
    final isCoach = ref.watch(isCoachProvider);
    final isMember = ref.watch(isMemberProvider);
    final isGuest = ref.watch(isGuestProvider);
    final membership = ref.watch(effectiveClubMembershipProvider);
    final sessionsAsync = ref.watch(sessionsStreamProvider);
    final sessionsByDate = ref.watch(filteredSessionsByDateProvider);
    final selectedSessions = ref.watch(selectedDaySessionsProvider);
    final upcoming = _upcomingSessions(ref.watch(filteredSessionsProvider));
    final clubs =
        ref.watch(clubsStreamProvider).valueOrNull ?? const <ClubModel>[];
    final monthClubs = _clubsInMonth(sessionsByDate, _focusedDay, clubs);
    final announcements = ref.watch(filteredAnnouncementsProvider);
    final latestAnnouncement =
        announcements.isEmpty ? null : announcements.first;
    final wide = isWideLayout(context);

    return Scaffold(
      backgroundColor: AppTokens.paper,
      appBar: AppBar(
        title: const Text('Lịch tập'),
        actions: [
          IconButton(
            tooltip: 'Thư Viện Nhỏ Việt Nhật',
            onPressed: openThuVienNho,
            icon: const Icon(Icons.menu_book_outlined),
          ),
        ],
      ),
      drawer: showPhoneManagementDrawer(
        context,
        isAdmin: isAdmin,
        isCoach: isCoach,
      )
          ? const AppDrawer()
          : null,
      body: sessionsAsync.when(
        loading: () => const LoadingWidget(),
        error: (e, _) => StreamErrorView(error: e),
        data: (_) => Builder(
          builder: (context) {
            const dowHeight = 28.0;
            final calendarColumn = Column(
              children: [
                const CoachInviteBannerList(),
                if (isMember && !membership.isActive)
                  _ClubStatusBanner(membership: membership),
                const _SessionTypeTabs(),
                _MonthHeader(
                  month: _focusedDay,
                  onPrevious: () => _shiftMonth(-1),
                  onNext: () => _shiftMonth(1),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 0),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppTokens.card,
                      borderRadius:
                          BorderRadius.circular(AppTokens.radiusCardLg),
                      border: Border.all(color: AppTokens.line),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(6, 8, 6, 10),
                      child: TableCalendar<SessionModel>(
                        locale: 'vi_VN',
                        firstDay: DateTime.utc(2024, 1, 1),
                        lastDay: DateTime.utc(2030, 12, 31),
                        focusedDay: _focusedDay,
                        startingDayOfWeek: StartingDayOfWeek.monday,
                        headerVisible: false,
                        daysOfWeekHeight: dowHeight,
                        sixWeekMonthsEnforced: false,
                        rowHeight: wide ? 78 : 56,
                        selectedDayPredicate: (day) =>
                            isSameDay(_selectedDay, day),
                        onPageChanged: (focused) {
                          setState(() => _focusedDay = focused);
                        },
                        onDaySelected: (selected, focused) {
                          setState(() {
                            _selectedDay = selected;
                            _focusedDay = focused;
                          });
                          ref.read(selectedDayProvider.notifier).state =
                              sessionDayKey(selected);
                        },
                        calendarStyle: const CalendarStyle(
                          cellMargin: EdgeInsets.zero,
                          cellPadding: EdgeInsets.zero,
                          outsideDaysVisible: true,
                        ),
                        calendarBuilders: CalendarBuilders(
                          dowBuilder: (context, day) =>
                              _WeekdayLabel(day: day),
                          prioritizedBuilder: (context, day, focused) {
                            final daySessions = [
                              ...(sessionsByDate[sessionDayKey(day)] ??
                                  const <SessionModel>[]),
                            ]..sort(
                                (a, b) => a.startTime.compareTo(b.startTime),
                              );
                            return _DayCell(
                              day: day,
                              inMonth: day.month == focused.month,
                              selected: isSameDay(day, _selectedDay),
                              today: isSameDay(day, DateTime.now()),
                              compact: !wide,
                              sessions: daySessions,
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                ),
                if (monthClubs.isNotEmpty) _ClubLegend(clubs: monthClubs),
                if (isGuest) const _GuestLoginBanner(),
                if (!wide)
                  _DayAgenda(
                    selectedDay: _selectedDay,
                    sessions: selectedSessions,
                    upcoming: upcoming,
                  ),
              ],
            );

            // Cuộn cả màn để danh sách buổi không bị ép khi tháng có 6 tuần.
            if (!wide) return SingleChildScrollView(child: calendarColumn);

            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 14,
                  child: SingleChildScrollView(child: calendarColumn),
                ),
                Expanded(
                  flex: 10,
                  child: _WideSidePanel(
                    selectedDay: _selectedDay,
                    sessions: selectedSessions,
                    upcoming: upcoming,
                    latestTitle: latestAnnouncement?.title,
                    latestDate: latestAnnouncement?.createdAt,
                  ),
                ),
              ],
            );
          },
        ),
      ),
      floatingActionButton: (isAdmin || isCoach)
          ? FloatingActionButton(
              onPressed: () =>
                  context.push('/session/new', extra: _selectedDay),
              child: const Icon(Icons.add),
            )
          : null,
    );
  }
}

List<SessionModel> _upcomingSessions(List<SessionModel> sessions) {
  final today = sessionDayKey(DateTime.now());
  final upcoming = sessions.where((session) {
    return !sessionDayKey(session.date).isBefore(today);
  }).toList()
    ..sort((a, b) {
      final byDate = a.date.compareTo(b.date);
      if (byDate != 0) return byDate;
      return a.startTime.compareTo(b.startTime);
    });
  return upcoming.take(3).toList();
}

List<({String name, Color color})> _clubsInMonth(
  Map<DateTime, List<SessionModel>> byDate,
  DateTime month,
  List<ClubModel> clubs,
) {
  final clubsById = {for (final club in clubs) club.id: club};
  final clubsByName = {
    for (final club in clubs) club.name.trim().toLowerCase(): club,
  };
  final seen = <String>{};
  final legend = <({String name, Color color})>[];
  for (final entry in byDate.entries) {
    if (entry.key.year != month.year || entry.key.month != month.month) {
      continue;
    }
    for (final session in entry.value) {
      final resolved = _resolveLegendClub(session, clubsById, clubsByName);
      if (seen.add(resolved.id)) {
        legend.add((name: resolved.name, color: session.clubColor));
      }
    }
  }
  return legend;
}

({String id, String name}) _resolveLegendClub(
  SessionModel session,
  Map<String, ClubModel> clubsById,
  Map<String, ClubModel> clubsByName,
) {
  final clubId = session.clubId?.trim() ?? '';
  if (clubId.isNotEmpty) {
    final club = clubsById[clubId];
    final catalogName = club?.name.trim() ?? '';
    final fallback = session.clubName.trim();
    return (
      id: clubId,
      name: catalogName.isNotEmpty
          ? catalogName
          : (fallback.isEmpty ? 'CLB' : fallback),
    );
  }

  final sessionName = session.clubName.trim();
  final matched = clubsByName[sessionName.toLowerCase()];
  if (matched != null) {
    return (id: matched.id, name: matched.name);
  }
  return (
    id: 'name:${sessionName.toLowerCase()}',
    name: sessionName.isEmpty ? 'CLB' : sessionName,
  );
}

String _weekdayDateLabel(DateTime day) {
  const names = [
    'Thứ hai',
    'Thứ ba',
    'Thứ tư',
    'Thứ năm',
    'Thứ sáu',
    'Thứ bảy',
    'Chủ nhật',
  ];
  return '${names[day.weekday - 1]}, ${DateFormat('dd/MM').format(day)}';
}

/// Hai mục của lịch tập: Phong trào và Thi đấu.
class _SessionTypeTabs extends ConsumerWidget {
  const _SessionTypeTabs();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(selectedSessionTypeProvider);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      child: SizedBox(
        width: double.infinity,
        child: SegmentedButton<SessionType>(
          showSelectedIcon: false,
          style: SegmentedButton.styleFrom(
            minimumSize: const Size(0, AppTokens.minTap),
            backgroundColor: AppTokens.card,
            foregroundColor: AppTokens.ink2,
            selectedBackgroundColor: AppTokens.primary,
            selectedForegroundColor: AppTokens.onPrimary,
            side: const BorderSide(color: AppTokens.line),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          segments: [
            for (final type in SessionType.values)
              ButtonSegment(value: type, label: Text(type.label)),
          ],
          selected: {selected},
          onSelectionChanged: (types) => ref
              .read(selectedSessionTypeProvider.notifier)
              .state = types.first,
        ),
      ),
    );
  }
}

class _MonthHeader extends StatelessWidget {
  final DateTime month;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  const _MonthHeader({
    required this.month,
    required this.onPrevious,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 16, 12, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text(
            '${month.month}',
            style: const TextStyle(
              color: AppTokens.primary,
              fontSize: 34,
              fontWeight: FontWeight.w800,
              height: 1,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Tháng ${month.month} · ${month.year}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppTokens.ink2,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          _MonthNavButton(
            tooltip: 'Tháng trước',
            icon: Icons.chevron_left,
            onPressed: onPrevious,
          ),
          const SizedBox(width: 6),
          _MonthNavButton(
            tooltip: 'Tháng sau',
            icon: Icons.chevron_right,
            onPressed: onNext,
          ),
        ],
      ),
    );
  }
}

class _MonthNavButton extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  const _MonthNavButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AppTokens.card,
        shape: const CircleBorder(
          side: BorderSide(color: AppTokens.line),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: AppTokens.minTap,
            height: AppTokens.minTap,
            child: Icon(icon, color: AppTokens.ink, size: 22),
          ),
        ),
      ),
    );
  }
}

class _WeekdayLabel extends StatelessWidget {
  final DateTime day;

  const _WeekdayLabel({required this.day});

  @override
  Widget build(BuildContext context) {
    const names = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];
    final sunday = day.weekday == DateTime.sunday;
    return Center(
      child: Text(
        names[day.weekday - 1],
        style: TextStyle(
          color: sunday ? AppTokens.primary : AppTokens.ink2,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  final DateTime day;
  final bool inMonth;
  final bool selected;
  final bool today;
  final bool compact;
  final List<SessionModel> sessions;

  const _DayCell({
    required this.day,
    required this.inMonth,
    required this.selected,
    required this.today,
    required this.compact,
    required this.sessions,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final sunday = day.weekday == DateTime.sunday;
        final roomy = !compact && constraints.maxWidth >= 78;
        final numberColor = today
            ? AppTokens.onPrimary
            : !inMonth
                ? AppTokens.otherMonth
                : sunday
                    ? AppTokens.primary
                    : AppTokens.ink;
        final visible = sessions.take(compact ? 1 : 2).toList();
        final extra = sessions.length - visible.length;

        return SizedBox(
          width: constraints.maxWidth.isFinite ? constraints.maxWidth : null,
          height: constraints.maxHeight.isFinite ? constraints.maxHeight : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 1),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: selected ? AppTokens.primary : Colors.transparent,
                  width: 2,
                ),
              ),
              padding: const EdgeInsets.fromLTRB(2, 1, 2, 2),
              clipBehavior: Clip.hardEdge,
              child: Column(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    alignment: Alignment.center,
                    decoration: today
                        ? const BoxDecoration(
                            color: AppTokens.ink,
                            shape: BoxShape.circle,
                          )
                        : null,
                    child: Text(
                      '${day.day}',
                      style: TextStyle(
                        color: numberColor,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        height: 1,
                      ),
                    ),
                  ),
                  for (final session in visible)
                    _SessionChip(session: session, roomy: roomy),
                  if (extra > 0)
                    Text(
                      '+$extra',
                      style: const TextStyle(
                        color: AppTokens.ink2,
                        fontSize: AppTokens.chipTime,
                        fontWeight: FontWeight.w700,
                        height: 1.1,
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SessionChip extends StatelessWidget {
  final SessionModel session;
  final bool roomy;

  const _SessionChip({required this.session, required this.roomy});

  @override
  Widget build(BuildContext context) {
    final label = roomy
        ? '${session.startTime}–${session.endTime}'
        : session.startTime;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 1),
      padding: const EdgeInsets.symmetric(vertical: 1),
      decoration: BoxDecoration(
        color: session.clubColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: AppTokens.onClubColor(session.clubColor),
          fontSize: AppTokens.chipTime,
          fontWeight: FontWeight.w700,
          height: 1.2,
        ),
      ),
    );
  }
}

class _ClubLegend extends StatelessWidget {
  final List<({String name, Color color})> clubs;

  const _ClubLegend({required this.clubs});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: Wrap(
        spacing: 12,
        runSpacing: 6,
        children: [
          for (final club in clubs)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: club.color,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                const SizedBox(width: 5),
                Text(
                  club.name,
                  style: const TextStyle(
                    color: AppTokens.ink2,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _GuestLoginBanner extends StatelessWidget {
  const _GuestLoginBanner();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
      child: Material(
        color: AppTokens.redSoft,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'Đăng nhập để xem lịch nhóm và đăng ký vào CLB',
                  style: TextStyle(
                    color: AppTokens.noteInk,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => context.push('/login'),
                child: const Text('Đăng nhập'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WideSidePanel extends StatelessWidget {
  final DateTime selectedDay;
  final List<SessionModel> sessions;
  final List<SessionModel> upcoming;
  final String? latestTitle;
  final DateTime? latestDate;

  const _WideSidePanel({
    required this.selectedDay,
    required this.sessions,
    required this.upcoming,
    required this.latestTitle,
    required this.latestDate,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(8, 16, 20, 24),
      children: [
        _SectionLabel(_weekdayDateLabel(selectedDay)),
        if (sessions.isEmpty)
          const Padding(
            padding: EdgeInsets.fromLTRB(6, 0, 6, 8),
            child: Text(
              'Không có buổi tập ngày này',
              style: TextStyle(color: AppTokens.ink2, fontSize: 14),
            ),
          )
        else
          for (final session in sessions) SessionAgendaCard(session: session),
        const _SectionLabel('Sắp tới'),
        if (upcoming.isEmpty)
          const Padding(
            padding: EdgeInsets.fromLTRB(6, 0, 6, 8),
            child: Text(
              'Chưa có buổi tập sắp tới',
              style: TextStyle(color: AppTokens.ink2, fontSize: 14),
            ),
          )
        else
          for (final session in upcoming)
            SessionAgendaCard(
              session: session,
              subtitleDate: session.date,
            ),
        if (latestTitle != null) ...[
          const _SectionLabel('Thông báo mới nhất'),
          Material(
            color: AppTokens.card,
            borderRadius: BorderRadius.circular(AppTokens.radiusCardLg),
            child: InkWell(
              borderRadius: BorderRadius.circular(AppTokens.radiusCardLg),
              onTap: () => context.go('/announcements'),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      latestTitle!,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppTokens.ink,
                      ),
                    ),
                    if (latestDate != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Thông báo · ${DateFormat('dd/MM/yyyy').format(latestDate!)}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTokens.muted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _DayAgenda extends StatelessWidget {
  final DateTime selectedDay;
  final List<SessionModel> sessions;
  final List<SessionModel> upcoming;

  const _DayAgenda({
    required this.selectedDay,
    required this.sessions,
    required this.upcoming,
  });

  @override
  Widget build(BuildContext context) {
    if (sessions.isEmpty) {
      return _agendaColumn(
        [
          const _SectionLabel('Sắp tới'),
          if (upcoming.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Text(
                'Chưa có buổi tập sắp tới',
                style: TextStyle(color: AppTokens.ink2, fontSize: 14),
              ),
            )
          else
            for (final session in upcoming)
              SessionAgendaCard(
                session: session,
                subtitleDate: session.date,
              ),
        ],
      );
    }

    return _agendaColumn(
      [
        _SectionLabel(_weekdayDateLabel(selectedDay)),
        for (final session in sessions) SessionAgendaCard(session: session),
      ],
    );
  }

  Widget _agendaColumn(List<Widget> children) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 10, 6, 8),
      child: Text(
        text,
        style: const TextStyle(
          color: AppTokens.ink2,
          fontSize: 13,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}

class SessionAgendaCard extends StatelessWidget {
  final SessionModel session;
  final DateTime? subtitleDate;

  const SessionAgendaCard({
    super.key,
    required this.session,
    this.subtitleDate,
  });

  @override
  Widget build(BuildContext context) {
    final location = session.location.trim();
    final dateBit = subtitleDate == null
        ? location
        : [
            DateFormat('E dd/MM', 'vi_VN').format(subtitleDate!),
            if (location.isNotEmpty) location,
          ].join(' · ');

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: AppTokens.card,
        borderRadius: BorderRadius.circular(AppTokens.radiusCard),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTokens.radiusCard),
          onTap: () => showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
            ),
            builder: (_) => SessionDetailSheet(session: session),
          ),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  width: 4,
                  margin: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: session.clubColor,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 56,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                session.startTime,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 16,
                                  color: AppTokens.ink,
                                ),
                              ),
                              Text(
                                '→ ${session.endTime}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w500,
                                  fontSize: 12,
                                  color: AppTokens.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                session.title,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                  color: AppTokens.ink,
                                ),
                              ),
                              if (dateBit.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  dateBit,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppTokens.ink2,
                                  ),
                                ),
                              ],
                              if (session.clubName.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppTokens.redSoft,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    session.clubName,
                                    style: const TextStyle(
                                      color: AppTokens.primary,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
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
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ClubStatusBanner extends StatelessWidget {
  final MyClubMembership membership;
  const _ClubStatusBanner({required this.membership});

  @override
  Widget build(BuildContext context) {
    final pending = membership.isPending;
    final color = pending ? AppTokens.warning : AppTokens.ink2;
    return Material(
      color: pending ? AppTokens.warningSoft : AppTokens.redSoft,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            Icon(
              pending ? Icons.hourglass_top : Icons.info_outline,
              color: color,
              size: 20,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                pending
                    ? 'Chờ duyệt: ${membership.clubName ?? 'câu lạc bộ'}'
                    : 'Bạn chưa vào CLB — Đăng ký ngay',
                style: TextStyle(color: color, fontWeight: FontWeight.w600),
              ),
            ),
            if (!pending)
              TextButton(
                onPressed: () => context.push('/club/join'),
                child: const Text('Đăng ký ngay'),
              ),
          ],
        ),
      ),
    );
  }
}
