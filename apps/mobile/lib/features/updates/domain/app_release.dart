import 'dart:convert';

/// The newest app build on the church's download site, from its `version.json`.
class AppRelease {
  const AppRelease({
    required this.version,
    required this.build,
    required this.apkUrl,
    this.storeUrl,
  });

  /// Reads `version.json`; null when it isn't JSON or lacks a field, so a broken file or
  /// a Wi-Fi login page never shows a notice.
  static AppRelease? parse(String source) {
    final Object? json;
    try {
      json = jsonDecode(source);
    } on FormatException {
      return null;
    }
    if (json is! Map<String, Object?>) return null;
    final version = json['version'];
    final build = json['build'];
    final apk = _https(json['apkUrl']);
    if (version is! String || build is! int || build < 1 || apk == null) {
      return null;
    }
    return AppRelease(
      version: version,
      build: build,
      apkUrl: apk,
      storeUrl: _https(json['storeUrl']),
    );
  }

  static Uri? _https(Object? value) {
    if (value is! String) return null;
    final uri = Uri.tryParse(value);
    return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty
        ? uri
        : null;
  }

  final String version;
  final int build;

  /// This build's own file (the QR code points at the stable "latest" name instead).
  final Uri apkUrl;

  /// The app's Google Play page, once it is there.
  final Uri? storeUrl;

  String toJsonString() => jsonEncode({
    'version': version,
    'build': build,
    'apkUrl': '$apkUrl',
    'storeUrl': storeUrl?.toString(),
  });
}
