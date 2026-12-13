import 'package:flutter/foundation.dart';

String configuredApiBaseUrl() {
  const configured = String.fromEnvironment('API_BASE_URL');
  final value = configured.isNotEmpty
      ? configured
      : defaultTargetPlatform == TargetPlatform.android
      ? 'http://10.0.2.2:8080'
      : 'http://localhost:8080';
  final uri = Uri.tryParse(value);
  if (uri == null ||
      !uri.hasAuthority ||
      !['http', 'https'].contains(uri.scheme) ||
      uri.userInfo.isNotEmpty ||
      uri.hasQuery ||
      uri.hasFragment ||
      (uri.path.isNotEmpty && uri.path != '/') ||
      (kReleaseMode && (configured.isEmpty || uri.scheme != 'https'))) {
    throw StateError('API_BASE_URL must be an origin; release requires HTTPS.');
  }
  return value.replaceFirst(RegExp(r'/+$'), '');
}
