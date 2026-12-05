import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Values from the church settings file (ADR 0007), passed to the build with
/// `--dart-define-from-file`. Only public values belong there.
class ChurchConfig {
  const ChurchConfig({
    this.primary = defaultPrimary,
    this.accent = defaultAccent,
    this.updateUrl,
  });

  /// Reads `BRAND_PRIMARY`, `BRAND_ACCENT` and `UPDATE_URL`.
  factory ChurchConfig.fromEnvironment() => ChurchConfig(
    primary:
        parseHexColor(const String.fromEnvironment('BRAND_PRIMARY')) ??
        defaultPrimary,
    accent:
        parseHexColor(const String.fromEnvironment('BRAND_ACCENT')) ??
        defaultAccent,
    updateUrl: parseUpdateUrl(const String.fromEnvironment('UPDATE_URL')),
  );

  /// Neutral ink blue and oxblood, used until a church sets its own colours.
  static const defaultPrimary = Color(0xFF24426B);
  static const defaultAccent = Color(0xFF8E2C3A);

  /// Numbers, buttons and the reading band.
  final Color primary;

  /// Kickers and verse numbers.
  final Color accent;

  /// The download site's `version.json`, read by sideloaded Android copies to offer
  /// newer builds; null turns the check off.
  final Uri? updateUrl;
}

/// Parses "#RRGGBB" or "RRGGBB"; null for anything else.
Color? parseHexColor(String value) {
  final hex = value.trim().replaceFirst('#', '');
  if (!RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(hex)) return null;
  return Color(0xFF000000 | int.parse(hex, radix: 16));
}

/// An https link, or null (which turns the update check off).
Uri? parseUpdateUrl(String value) {
  final uri = Uri.tryParse(value.trim());
  return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty
      ? uri
      : null;
}

final churchConfigProvider = Provider<ChurchConfig>(
  (ref) => ChurchConfig.fromEnvironment(),
);

/// The church's round logo for Home, made by `tool/church_branding.dart`. `StartupApp`
/// loads it once ([loadChurchLogo]); null when the build has none, as in tests.
final churchLogoProvider = Provider<ImageProvider?>((ref) => null);

/// Loads `assets/content/church_logo.png`, or null when the build has no logo.
Future<ImageProvider?> loadChurchLogo() async {
  try {
    final data = await rootBundle.load('assets/content/church_logo.png');
    return MemoryImage(
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    );
  } on FlutterError {
    return null;
  }
}
