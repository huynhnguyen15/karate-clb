import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../auth/account_profile_validators.dart';
import '../auth/auth_provider.dart';
import 'club_model.dart';
import 'club_provider.dart';
import 'coach_invite_banner.dart';
import 'coach_invite_model.dart';

class CoachInviteScreen extends ConsumerStatefulWidget {
  final String clubId;
  final String email;

  const CoachInviteScreen({
    super.key,
    this.clubId = '',
    this.email = '',
  });

  @override
  ConsumerState<CoachInviteScreen> createState() => _CoachInviteScreenState();
}

class _CoachInviteScreenState extends ConsumerState<CoachInviteScreen> {
  final _emailCtrl = TextEditingController();
  bool _signingIn = false;
  bool _handledLink = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final parsed = parseCoachInviteLink(_currentLink());
    final email = normalizeCoachEmail(
      widget.email.isNotEmpty ? widget.email : parsed.email,
    );
    _emailCtrl.text = email;
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeCompleteEmailLink());
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  String _currentLink() => Uri.base.toString();

  String get _clubId {
    if (widget.clubId.trim().isNotEmpty) return widget.clubId.trim();
    return parseCoachInviteLink(_currentLink()).clubId;
  }

  Future<void> _maybeCompleteEmailLink() async {
    if (_handledLink || !mounted) return;
    final auth = ref.read(authRepositoryProvider);
    final link = _currentLink();
    if (!auth.isSignInWithEmailLink(link)) return;
    _handledLink = true;

    final user = auth.currentUser;
    final inviteEmail = normalizeCoachEmail(_emailCtrl.text);
    if (user != null) {
      if (inviteEmail.isEmpty ||
          inviteEmailMatchesUser(
            inviteEmail: inviteEmail,
            userEmail: user.email,
          )) {
        _clearAuthQuery();
        return;
      }
      setState(() {
        _error =
            'Lời mời gửi tới ${inviteEmail.isEmpty ? user.email : inviteEmail}. Hãy đăng xuất rồi mở lại link.';
      });
      return;
    }

    if (inviteEmail.isEmpty) {
      setState(() {});
      return;
    }
    await _signInWithLink(inviteEmail);
  }

  Future<void> _signInWithLink(String email) async {
    setState(() {
      _signingIn = true;
      _error = null;
    });
    try {
      await ref.read(authRepositoryProvider).signInWithEmailLink(
            email: email,
            emailLink: _currentLink(),
          );
      if (!mounted) return;
      _clearAuthQuery();
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message?.trim().isNotEmpty == true
            ? e.message!.trim()
            : 'Không đăng nhập được từ link. Hãy thử lại.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Không đăng nhập được từ link. Hãy thử lại.';
      });
    } finally {
      if (mounted) setState(() => _signingIn = false);
    }
  }

  void _clearAuthQuery() {
    final clubId = _clubId;
    final email = normalizeCoachEmail(_emailCtrl.text);
    final params = <String, String>{
      if (clubId.isNotEmpty) 'clubId': clubId,
      if (email.isNotEmpty) 'email': email,
    };
    final query = params.entries
        .map((e) =>
            '${Uri.encodeQueryComponent(e.key)}=${Uri.encodeQueryComponent(e.value)}')
        .join('&');
    context.go(query.isEmpty ? '/coach-invite' : '/coach-invite?$query');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = ref.watch(authStateProvider).valueOrNull;
    final parsedEmail = normalizeCoachEmail(_emailCtrl.text);
    final auth = ref.read(authRepositoryProvider);
    final isEmailLink = auth.isSignInWithEmailLink(_currentLink());

    return Scaffold(
      appBar: AppBar(
        title: const Text('Lời mời HLV'),
        leading: IconButton(
          tooltip: 'Đóng',
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/');
            }
          },
          icon: const Icon(Icons.close),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_error != null) ...[
            Text(
              _error!,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
            const SizedBox(height: 16),
          ],
          if (user == null) ...[
            Text(
              isEmailLink
                  ? 'Xác nhận email để mở lời mời HLV.'
                  : 'Đăng nhập bằng email được mời để xem lời mời.',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _emailCtrl,
              enabled: !_signingIn,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(
                labelText: 'Email *',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.email_outlined),
              ),
              validator: validateAccountEmail,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 16),
            if (isEmailLink)
              FilledButton(
                onPressed: _signingIn
                    ? null
                    : () {
                        final error = validateAccountEmail(_emailCtrl.text);
                        if (error != null) {
                          setState(() => _error = error);
                          return;
                        }
                        _signInWithLink(normalizeCoachEmail(_emailCtrl.text));
                      },
                child: _signingIn
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Tiếp tục'),
              )
            else
              FilledButton(
                onPressed: () => context.go('/login'),
                child: const Text('Đăng nhập'),
              ),
          ] else
            _SignedInInviteBody(
              clubId: _clubId,
              inviteEmail: parsedEmail,
            ),
        ],
      ),
    );
  }
}

class _SignedInInviteBody extends ConsumerWidget {
  final String clubId;
  final String inviteEmail;

  const _SignedInInviteBody({
    required this.clubId,
    required this.inviteEmail,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final user = ref.watch(authStateProvider).valueOrNull;
    if (user == null) return const SizedBox.shrink();

    if (inviteEmail.isNotEmpty &&
        !inviteEmailMatchesUser(
          inviteEmail: inviteEmail,
          userEmail: user.email,
        )) {
      return Text(
        'Lời mời gửi tới $inviteEmail. Hãy đăng xuất rồi mở lại link.',
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.error,
        ),
      );
    }

    if (!user.emailVerified) {
      return Text(
        'Hãy xác minh email rồi mở lại lời mời.',
        style: theme.textTheme.bodyMedium,
      );
    }

    final invitesAsync = ref.watch(myPendingCoachInvitesProvider);
    return invitesAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Text('Lỗi: $e'),
      data: (invites) {
        final visible = clubId.isEmpty
            ? invites
            : invites.where((invite) => invite.clubId == clubId).toList();
        if (visible.isEmpty) {
          return Text(
            'Không có lời mời HLV đang chờ.',
            style: theme.textTheme.bodyMedium,
          );
        }
        return Column(
          children: [
            for (final invite in visible)
              CoachInviteCard(
                invite: invite,
                onResolved: () {
                  if (context.mounted) context.go('/');
                },
              ),
          ],
        );
      },
    );
  }
}

/// Nếu app mở bằng email link mà chưa ở `/coach-invite`, chuyển tới đó.
void openCoachInviteFromEmailLink(GoRouter router) {
  try {
    final link = Uri.base.toString();
    if (!FirebaseAuth.instance.isSignInWithEmailLink(link)) return;
    final parsed = parseCoachInviteLink(link);
    final params = <String, String>{
      if (parsed.clubId.isNotEmpty) 'clubId': parsed.clubId,
      if (parsed.email.isNotEmpty) 'email': parsed.email,
    };
    final query = params.entries
        .map((e) =>
            '${Uri.encodeQueryComponent(e.key)}=${Uri.encodeQueryComponent(e.value)}')
        .join('&');
    final target = query.isEmpty ? '/coach-invite' : '/coach-invite?$query';
    if (router.state.matchedLocation == '/coach-invite') return;
    router.go(target);
  } catch (_) {
    // Firebase chưa sẵn sàng hoặc không phải email link.
  }
}
