import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../firebase_options_dev.dart';
import '../../firebase_options_prod.dart';
import 'app_config.dart';

/// Picks Firebase options for [AppConfig.appEnv] (`dev` or `prod`).
FirebaseOptions get currentFirebaseOptions {
  switch (AppConfig.appEnv) {
    case 'prod':
      return DefaultFirebaseOptionsProd.currentPlatform;
    case 'dev':
      return DefaultFirebaseOptionsDev.currentPlatform;
    default:
      throw UnsupportedError(
        'Unknown APP_ENV "${AppConfig.appEnv}". Use dev or prod.',
      );
  }
}

/// Logs and asserts when a native `--flavor` does not match `APP_ENV`.
///
/// Web has no flavor, so a null [appFlavor] is ignored.
void assertFlavorMatchesEnv() {
  final flavor = appFlavor;
  if (flavor == null || flavor.isEmpty) {
    return;
  }
  if (flavor == AppConfig.appEnv) {
    return;
  }
  final message =
      'Flavor mismatch: appFlavor=$flavor APP_ENV=${AppConfig.appEnv}. '
      'Use matching --flavor and --dart-define-from-file.';
  debugPrint(message);
  assert(false, message);
}
