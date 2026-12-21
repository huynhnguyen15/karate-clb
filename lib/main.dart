import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'core/config/firebase_env.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/account_deletion.dart';
import 'features/auth/coach_profile_bootstrap.dart';
import 'features/clubs/coach_invite_screen.dart';
import 'features/notifications/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  assertFlavorMatchesEnv();
  await Firebase.initializeApp(options: currentFirebaseOptions);
  await initializeDateFormatting('vi_VN', null);
  // Push setup must not block the first frame. A Personal Team iOS build
  // has no APNs token, and subscribeToTopic can throw or hang.
  unawaited(() async {
    try {
      await NotificationService.init();
    } catch (error, stackTrace) {
      debugPrint('NotificationService.init failed: $error\n$stackTrace');
    }
  }());
  runApp(const ProviderScope(child: ClbApp()));
}

class ClbApp extends ConsumerStatefulWidget {
  const ClbApp({super.key});

  @override
  ConsumerState<ClbApp> createState() => _ClbAppState();
}

class _ClbAppState extends ConsumerState<ClbApp> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      openCoachInviteFromEmailLink(ref.read(appRouterProvider));
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(coachProfileBootstrapProvider);
    ref.watch(accountDeletionAuthGuardProvider);
    final router = ref.watch(appRouterProvider);
    return MaterialApp.router(
      title: kIsWeb ? 'Lịch Tập Akabane' : 'CLB Lịch Tập',
      theme: appTheme,
      routerConfig: router,
      debugShowCheckedModeBanner: false,
    );
  }
}
