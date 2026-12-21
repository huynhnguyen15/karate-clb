import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';

import '../auth/auth_provider.dart';
import '../clubs/club_provider.dart';
import '../clubs/coach_invite_banner.dart';
import 'schedule_provider.dart';
import 'session_detail_sheet.dart';
import 'holidays.dart';
import 'month_header_art.dart';
import 'session_model.dart';
import '../../shared/linked_notes.dart';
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
    _focusedDay = DateTime.now();
    _selectedDay = DateTime.now();
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = ref.watch(isAdminProvider);
    final isCoach = ref.watch(isCoachProvider);
    final isMember = ref.watch(isMemberProvider);
    final membership = ref.watch(effectiveClubMembershipProvider);
    final sessionsAsync = ref.watch(sessionsStreamProvider);
    final sessionsByDate = ref.watch(filteredSessionsByDateProvider);
    final selectedSessions = ref.watch(selectedDaySessionsProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF3F7FB),
      appBar: AppBar(
        title: const Text('Lịch tập luyện'),
        actions: [
          IconButton(
            tooltip: 'Thư Viện Nhỏ Việt Nhật',
            onPressed: openThuVienNho,
            icon: const Icon(Icons.menu_book_outlined),
          ),
        ],
      ),
      drawer: showManagementDrawer(isAdmin: isAdmin, isCoach: isCoach)
          ? const AppDrawer()
          : null,
      body: sessionsAsync.when(
        loading: () => const LoadingWidget(),
        error: (e, _) => StreamErrorView(error: e),
        data: (_) => LayoutBuilder(
          builder: (context, constraints) {
            const headerHeight = 78.0;
            const dowHeight = 34.0;
            final rowHeight =
                ((constraints.maxHeight - headerHeight - dowHeight - 160) / 6)
                    .clamp(40.0, 64.0);
            return Column(
          children: [
            const CoachInviteBannerList(),
            if (isMember && !membership.isActive)
              _ClubStatusBanner(membership: membership),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 4),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(15),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _PosterHeader(
                        month: _focusedDay,
                        onPrevious: () => setState(() {
                          _focusedDay = DateTime(
                            _focusedDay.year,
                            _focusedDay.month - 1,
                          );
                        }),
                        onNext: () => setState(() {
                          _focusedDay = DateTime(
                            _focusedDay.year,
                            _focusedDay.month + 1,
                          );
                        }),
                      ),
                      UnconstrainedBox(
                        constrainedAxis: Axis.horizontal,
                        alignment: Alignment.topCenter,
                        child: SizedBox(
                          width: constraints.maxWidth - 20,
                          child: TableCalendar<SessionModel>(
                        locale: 'vi_VN',
                        firstDay: DateTime.utc(2024, 1, 1),
                        lastDay: DateTime.utc(2030, 12, 31),
                        focusedDay: _focusedDay,
                        startingDayOfWeek: StartingDayOfWeek.monday,
                        headerVisible: false,
                        daysOfWeekHeight: dowHeight,
                        rowHeight: rowHeight,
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
                              selected;
                        },
                        calendarStyle: const CalendarStyle(
                          cellMargin: EdgeInsets.zero,
                          cellPadding: EdgeInsets.zero,
                          tableBorder: TableBorder(
                            horizontalInside: BorderSide(
                              color: Color(0xFFE3EAF2),
                            ),
                            verticalInside: BorderSide(
                              color: Color(0xFFE3EAF2),
                            ),
                          ),
                        ),
                        calendarBuilders: CalendarBuilders(
                          dowBuilder: (context, day) =>
                              _WeekdayLabel(day: day),
                          prioritizedBuilder: (context, day, focused) {
                            final key = DateTime(
                              day.year,
                              day.month,
                              day.day,
                            );
                            return _PosterDayCell(
                              day: day,
                              inMonth: day.month == focused.month,
                              selected: isSameDay(day, _selectedDay),
                              sessions: sessionsByDate[key] ?? const [],
                            );
                          },
                        ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Text(
                    DateFormat('dd/MM/yyyy').format(_selectedDay),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const Spacer(),
                  Text('${selectedSessions.length} buổi tập',
                      style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
            Expanded(
              child: selectedSessions.isEmpty
                  ? Center(
                      child: Text(
                        'Không có buổi tập nào',
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(color: Colors.grey),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: selectedSessions.length,
                      itemBuilder: (context, index) {
                        final session = selectedSessions[index];
                        return _SessionTile(session: session);
                      },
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

class _ClubStatusBanner extends StatelessWidget {
  final MyClubMembership membership;
  const _ClubStatusBanner({required this.membership});

  @override
  Widget build(BuildContext context) {
    final pending = membership.isPending;
    final color = pending ? Colors.orange.shade800 : Colors.blue.shade800;
    return Material(
      color: pending ? Colors.orange.shade50 : Colors.blue.shade50,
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

class _SessionTile extends StatelessWidget {
  final SessionModel session;

  const _SessionTile({required this.session});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
          ),
          builder: (_) => SessionDetailSheet(session: session),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (session.clubName.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: session.clubColor,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        session.clubName.toUpperCase(),
                        style: TextStyle(
                          color: session.clubTextColor,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  const Spacer(),
                  Text(
                    '${session.startTime} – ${session.endTime}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                session.title,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                ),
              ),
              if (session.location.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(session.location),
              ],
              if (session.notes.isNotEmpty) ...[
                const SizedBox(height: 4),
                LinkedNotes(
                  text: session.notes,
                  style: TextStyle(color: Colors.grey.shade700),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

const _saturday = Color(0xFF1565C0);
const _sunday = Color(0xFFE53935);
const _ink = Color(0xFF263238);

class _PosterHeader extends StatelessWidget {
  final DateTime month;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  const _PosterHeader({
    required this.month,
    required this.onPrevious,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    final dark = month.month == 7 || month.month == 9;
    final ink = dark ? Colors.white : const Color(0xFF1A5FA8);
    final number = dark ? Colors.white : const Color(0xFF1E6FBF);
    final chevron = dark ? Colors.white : _saturday;
    return SizedBox(
      height: 78,
      child: Stack(
        fit: StackFit.expand,
        children: [
          MonthHeaderArt(month: month.month),
          Row(
            children: [
              IconButton(
                onPressed: onPrevious,
                icon: Icon(Icons.chevron_left, color: chevron),
              ),
              Text(
                '${month.month}',
                style: TextStyle(
                  color: number,
                  fontSize: 40,
                  fontWeight: FontWeight.w900,
                  height: 1,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                '${month.year}',
                style: TextStyle(
                  color: ink,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  height: 1,
                ),
              ),
              const Spacer(),
              IconButton(
                onPressed: onNext,
                icon: Icon(Icons.chevron_right, color: chevron),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WeekdayLabel extends StatelessWidget {
  final DateTime day;

  const _WeekdayLabel({required this.day});

  @override
  Widget build(BuildContext context) {
    const names = [
      'Thứ Hai',
      'Thứ Ba',
      'Thứ Tư',
      'Thứ Năm',
      'Thứ Sáu',
      'Thứ Bảy',
      'Chủ Nhật',
    ];
    final saturday = day.weekday == DateTime.saturday;
    final sunday = day.weekday == DateTime.sunday;
    final bg = sunday
        ? _sunday
        : saturday
            ? _saturday
            : const Color(0xFFF7FBFF);
    final fg = saturday || sunday ? Colors.white : const Color(0xFF546E7A);
    return ColoredBox(
      color: bg,
      child: Center(
        child: Text(
          names[day.weekday - 1],
          textAlign: TextAlign.center,
          maxLines: 2,
          style: TextStyle(
            color: fg,
            fontSize: 10,
            fontWeight: FontWeight.w800,
            height: 1.05,
          ),
        ),
      ),
    );
  }
}

class _PosterDayCell extends StatelessWidget {
  final DateTime day;
  final bool inMonth;
  final bool selected;
  final List<SessionModel> sessions;

  const _PosterDayCell({
    required this.day,
    required this.inMonth,
    required this.selected,
    required this.sessions,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final saturday = day.weekday == DateTime.saturday;
        final sunday = day.weekday == DateTime.sunday;
        final christmas = inMonth && day.month == 12 && day.day == 24;
        // Ngày lễ tháng khác chỉ là ô thường, không tô màu và không ghi tên.
        final japanese = inMonth ? japaneseHolidayOn(day) : null;
        final vietnamese = inMonth ? vietnameseHolidayOn(day) : null;
        // Ô rộng đủ chỗ cho tên CLB và giờ. Ô điện thoại chỉ hiện giờ.
        final roomy = constraints.maxWidth >= 88;
        const gold = Color(0xFFF9A825);
        final numberColor = japanese != null
            ? _sunday
            : vietnamese != null
                ? gold
                : !inMonth
                    ? const Color(0xFFB0B8C4)
                    : sunday
                        ? _sunday
                        : saturday
                            ? _saturday
                            : _ink;
        final bg = japanese != null
            ? const Color(0xFFFFEBEE)
            : vietnamese != null
                ? const Color(0xFFFFF8E1)
                : sunday
                    ? const Color(0xFFFFF4F4)
                    : saturday
                        ? const Color(0xFFF4F9FF)
                        : Colors.white;

        return SizedBox.expand(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: selected ? const Color(0xFFD6E8FA) : bg,
              border: selected
                  ? Border.all(color: const Color(0xFF1E6FBF), width: 2)
                  : null,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(2, 3, 2, 2),
                child: ClipRect(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      '${day.day}',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: numberColor,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        height: 1,
                      ),
                    ),
                    if (christmas)
                      const Text(
                        'Christmas',
                        maxLines: 1,
                        textAlign: TextAlign.center,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Color(0xFF2E7D32),
                          fontSize: 8,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    if (japanese != null)
                      Text(
                        japanese,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontFamily: 'NotoSansJP',
                          color: _sunday,
                          fontSize: 8,
                          fontWeight: FontWeight.w700,
                          height: 1.05,
                        ),
                      ),
                    if (vietnamese != null)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(top: 1, right: 1),
                            child: Icon(Icons.star, size: 8, color: _sunday),
                          ),
                          Flexible(
                            child: Text(
                              vietnamese,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: gold,
                                fontSize: 8,
                                fontWeight: FontWeight.w800,
                                height: 1.05,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ...sessions
                        .take(japanese != null || vietnamese != null ? 1 : 2)
                        .map(
                          (session) => _SessionChip(
                            session: session,
                            roomy: roomy,
                          ),
                        ),
                  ],
                ),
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
    final place = session.location.trim();
    final time = '${session.startTime}–${session.endTime}';
    final style = TextStyle(
      color: session.clubTextColor,
      fontSize: roomy ? 9 : 8,
      fontWeight: FontWeight.bold,
      height: 1.05,
    );

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 2),
      padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
      decoration: BoxDecoration(
        color: session.clubColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: roomy
          ? Column(
              children: [
                if (place.isNotEmpty)
                  Text(
                    place,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: style,
                  ),
                Text(
                  time,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: style,
                ),
              ],
            )
          : FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                time,
                maxLines: 1,
                textAlign: TextAlign.center,
                style: style,
              ),
            ),
    );
  }
}
