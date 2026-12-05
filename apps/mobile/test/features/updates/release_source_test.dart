import 'dart:async';
import 'dart:io';

import 'package:church_app/features/updates/data/release_source.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late HttpServer server;
  late Future<void> Function(HttpRequest) handle;
  String? userAgent;

  // flutter_test answers every HttpClient request with 400; these tests need the real one.
  setUpAll(() => HttpOverrides.global = null);

  setUp(() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      userAgent = request.headers.value(HttpHeaders.userAgentHeader);
      await handle(request);
    });
  });
  tearDown(() => server.close(force: true));

  Uri url() => Uri.parse('http://127.0.0.1:${server.port}/version.json');
  const source = HttpReleaseSource(timeout: Duration(milliseconds: 300));

  test('reads a good file and sends no user agent', () async {
    handle = (r) async {
      r.response.write(
        '{"version": "1.0.1", "build": 7, '
        '"apkUrl": "https://get.example.org/a.apk"}',
      );
      await r.response.close();
    };
    final release = await source.fetch(url());
    expect(release?.build, 7);
    expect(userAgent, isNull);
  });

  test('a 404 gives null', () async {
    handle = (r) async {
      r.response.statusCode = 404;
      await r.response.close();
    };
    expect(await source.fetch(url()), isNull);
  });

  test('an HTML page gives null', () async {
    handle = (r) async {
      r.response.write('<html>Sign in to the Wi-Fi</html>');
      await r.response.close();
    };
    expect(await source.fetch(url()), isNull);
  });

  test('a server that never answers gives null after the timeout', () async {
    final never = Completer<void>();
    handle = (r) => never.future;
    expect(await source.fetch(url()), isNull);
    never.complete();
  });

  test('nothing listening gives null', () async {
    final port = server.port;
    await server.close(force: true);
    expect(
      await source.fetch(Uri.parse('http://127.0.0.1:$port/version.json')),
      isNull,
    );
  });
}
