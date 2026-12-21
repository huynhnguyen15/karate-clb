import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'club_provider.dart';
import 'club_repository.dart';
import 'coach_invite_model.dart';

class CoachInviteBannerList extends ConsumerWidget {
  const CoachInviteBannerList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final invites =
        ref.watch(myPendingCoachInvitesProvider).valueOrNull ?? const [];
    if (invites.isEmpty) return const SizedBox.shrink();
    return Column(
      children: [
        for (final invite in invites) CoachInviteCard(invite: invite),
      ],
    );
  }
}

class CoachInviteCard extends ConsumerStatefulWidget {
  final CoachInviteModel invite;
  final VoidCallback? onResolved;

  const CoachInviteCard({
    super.key,
    required this.invite,
    this.onResolved,
  });

  @override
  ConsumerState<CoachInviteCard> createState() => _CoachInviteCardState();
}

class _CoachInviteCardState extends ConsumerState<CoachInviteCard> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() action, String success) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(success)));
      widget.onResolved?.call();
    } catch (e) {
      if (!mounted) return;
      final message = e is ClubCoachException
          ? e.message
          : 'Không lưu được. Vui lòng thử lại.';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final clubName = widget.invite.clubName.trim().isEmpty
        ? 'câu lạc bộ'
        : widget.invite.clubName;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Material(
        color: theme.colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Bạn được mời làm HLV của $clubName',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _busy
                          ? null
                          : () => _run(
                                () => ref
                                    .read(coachInviteRepositoryProvider)
                                    .rejectInvite(
                                      clubId: widget.invite.clubId,
                                      email: widget.invite.email,
                                    ),
                                'Đã từ chối lời mời',
                              ),
                      child: const Text('Từ chối'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: _busy
                          ? null
                          : () => _run(
                                () => ref
                                    .read(coachInviteRepositoryProvider)
                                    .acceptInvite(
                                      clubId: widget.invite.clubId,
                                      email: widget.invite.email,
                                    ),
                                'Đã nhận lời mời HLV',
                              ),
                      child: _busy
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Đồng ý'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
