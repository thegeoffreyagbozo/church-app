import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../domain/app_release.dart';

/// Reads the church's `version.json`.
abstract interface class ReleaseSource {
  /// The release at [url], or null when it can't be read for any reason.
  Future<AppRelease?> fetch(Uri url);
}

/// A plain GET with no user agent, cookies or identifiers, given up after [timeout].
class HttpReleaseSource implements ReleaseSource {
  const HttpReleaseSource({this.timeout = const Duration(seconds: 5)});

  final Duration timeout;

  @override
  Future<AppRelease?> fetch(Uri url) async {
    final client = HttpClient()
      ..connectionTimeout = timeout
      ..userAgent = null;
    try {
      final body = await () async {
        final request = await client.getUrl(url);
        final response = await request.close();
        if (response.statusCode != HttpStatus.ok) {
          await response.drain<void>();
          return null;
        }
        return response.transform(utf8.decoder).join();
      }().timeout(timeout);
      return body == null ? null : AppRelease.parse(body);
    } on Exception {
      return null;
    } finally {
      client.close(force: true);
    }
  }
}
