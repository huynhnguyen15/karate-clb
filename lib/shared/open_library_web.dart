import 'package:web/web.dart' as web;

import '../core/config/app_config.dart';

Future<void> openThuVienNho() {
  // Open immediately. An awaited plugin call loses the click and the
  // browser blocks the new tab.
  web.window.open(AppConfig.libraryUrl, '_blank');
  return Future<void>.value();
}

Future<void> openExternalUrl(String url) {
  web.window.open(_withScheme(url), '_blank');
  return Future<void>.value();
}

String _withScheme(String url) {
  final trimmed = url.trim();
  if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
    return trimmed;
  }
  return 'https://$trimmed';
}
