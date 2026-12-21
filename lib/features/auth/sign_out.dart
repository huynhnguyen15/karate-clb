import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'auth_provider.dart';

/// Đăng xuất rồi mở màn "Bạn đã đăng xuất".
/// Chờ auth stream về null để redirect không đọc user cũ và đẩy về "/".
Future<void> signOutAndShowLoggedOut({
  required WidgetRef ref,
  required GoRouter router,
}) async {
  final auth = ref.read(authRepositoryProvider);
  await auth.signOut();
  if (auth.currentUser != null) {
    await auth.authStateChanges.firstWhere((user) => user == null);
  }
  router.go('/logged-out');
}
