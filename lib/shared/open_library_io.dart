import 'package:url_launcher/url_launcher.dart';

import '../core/config/app_config.dart';

Future<void> openThuVienNho() {
  return launchUrl(
    Uri.parse(AppConfig.libraryUrl),
    mode: LaunchMode.externalApplication,
  );
}

Future<void> openExternalUrl(String url) {
  return launchUrl(
    Uri.parse(_withScheme(url)),
    mode: LaunchMode.externalApplication,
  );
}

String _withScheme(String url) {
  final trimmed = url.trim();
  if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
    return trimmed;
  }
  return 'https://$trimmed';
}
