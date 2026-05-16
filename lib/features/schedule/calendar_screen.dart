import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';

import '../auth/auth_provider.dart';
import 'schedule_provider.dart';
import 'session_detail_sheet.dart';
import 'session_model.dart';
import '../../shared/widgets/app_drawer.dart';
import '../../shared/widgets/loading_widget.dart';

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
    final sessionsAsync = ref.watch(sessionsStreamProvider);
    final sessionsByDate = ref.watch(filteredSessionsByDateProvider);
    final selectedSessions = ref.watch(selectedDaySessionsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Lịch tập luyện')),
      drawer: const AppDrawer(),
      body: sessionsAsync.when(
        loading: () => const LoadingWidget(),
        error: (e, _) => Center(child: Text('Lỗi: $e')),
        data: (_) => Column(
          children: [
            TableCalendar<SessionModel>(
              locale: 'vi_VN',
              firstDay: DateTime.utc(2024, 1, 1),
              lastDay: DateTime.utc(2030, 12, 31),
              focusedDay: _focusedDay,
              selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
              eventLoader: (day) {
                final key = DateTime(day.year, day.month, day.day);
                return sessionsByDate[key] ?? [];
              },
              onDaySelected: (selected, focused) {
                setState(() {
                  _selectedDay = selected;
                  _focusedDay = focused;
                });
                ref.read(selectedDayProvider.notifier).state = selected;
              },
              calendarBuilders: CalendarBuilders(
                markerBuilder: (context, day, sessions) {
                  if (sessions.isEmpty) return const SizedBox.shrink();
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: sessions.take(3).map((s) {
                      return Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(top: 2, left: 2, right: 2),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 4, vertical: 2),
                        decoration: BoxDecoration(
                          color: s.clubColor,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          s.clubName.isEmpty ? 'CLB' : s.clubName,
                          textAlign: TextAlign.center,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: s.clubTextColor,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                            height: 1.2,
                          ),
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
              rowHeight: 64,
              calendarStyle: CalendarStyle(
                markersMaxCount: 0,
                selectedDecoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary,
                  shape: BoxShape.circle,
                ),
                todayDecoration: BoxDecoration(
                  color: Theme.of(context)
                      .colorScheme
                      .primary
                      .withValues(alpha: 0.4),
                  shape: BoxShape.circle,
                ),
              ),
              headerStyle: const HeaderStyle(
                formatButtonVisible: false,
                titleCentered: true,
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

class _SessionTile extends StatelessWidget {
  final SessionModel session;

  const _SessionTile({required this.session});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: session.clubColor,
          child: Text(
            session.clubName.isNotEmpty
                ? session.clubName[0].toUpperCase()
                : '?',
            style: TextStyle(
              color: session.clubTextColor,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(session.title,
                  style: const TextStyle(fontWeight: FontWeight.w600)),
            ),
            if (session.clubName.isNotEmpty) ...[
              const SizedBox(width: 6),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: session.clubColor,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  session.clubName,
                  style: TextStyle(
                    color: session.clubTextColor,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ],
        ),
        subtitle: Text(
            '${session.startTime} - ${session.endTime}  •  ${session.location}'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
          ),
          builder: (_) => SessionDetailSheet(session: session),
        ),
      ),
    );
  }
}
