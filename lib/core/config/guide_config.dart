import 'package:flutter/foundation.dart';

/// Open only the public guide, without passing session or patient data.
Uri? pregnancyGuideUri({
  String origin = const String.fromEnvironment('WEB_BASE_URL'),
  bool release = kReleaseMode,
}) {
  if (origin.isEmpty && !release) {
    origin = defaultTargetPlatform == TargetPlatform.android
        ? 'http://10.0.2.2:3000'
        : 'http://localhost:3000';
  }
  final uri = Uri.tryParse(origin);
  if (uri == null ||
      uri.host.isEmpty ||
      uri.userInfo.isNotEmpty ||
      uri.hasQuery ||
      uri.hasFragment ||
      (uri.path.isNotEmpty && uri.path != '/') ||
      !(uri.isScheme('https') || (!release && uri.isScheme('http')))) {
    return null;
  }
  return uri.replace(path: '/cam-nang-thai-ky');
}
