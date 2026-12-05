import 'package:church_app/features/updates/domain/app_release.dart';
import 'package:church_app/features/updates/domain/update_notice.dart';
import 'package:flutter_test/flutter_test.dart';

const _json =
    '{"version": "1.0.1", "build": 7, '
    '"apkUrl": "https://get.example.org/examplechurch-1.0.1-7.apk", "storeUrl": null}';

AppRelease _release({int build = 7, String? store}) => AppRelease(
  version: '1.0.$build',
  build: build,
  apkUrl: Uri.parse('https://get.example.org/a.apk'),
  storeUrl: store == null ? null : Uri.parse(store),
);

void main() {
  group('AppRelease.parse', () {
    test('reads version.json', () {
      final r = AppRelease.parse(_json)!;
      expect(r.version, '1.0.1');
      expect(r.build, 7);
      expect(r.apkUrl.toString(), endsWith('-1.0.1-7.apk'));
      expect(r.storeUrl, isNull);
    });

    test('round-trips through toJsonString', () {
      final r = AppRelease.parse(_json)!;
      final again = AppRelease.parse(r.toJsonString())!;
      expect(
        (again.version, again.build, again.apkUrl),
        (r.version, r.build, r.apkUrl),
      );
    });

    for (final (name, source) in [
      ('not JSON (a Wi-Fi login page)', '<html>Sign in</html>'),
      ('a list', '[]'),
      ('no build', '{"version": "1", "apkUrl": "https://a.org/x.apk"}'),
      (
        'a build of 0',
        '{"version": "1", "build": 0, "apkUrl": "https://a.org/x.apk"}',
      ),
      (
        'a text build',
        '{"version": "1", "build": "7", "apkUrl": "https://a.org/x.apk"}',
      ),
      (
        'an http link',
        '{"version": "1", "build": 7, "apkUrl": "http://a.org/x.apk"}',
      ),
      ('no link', '{"version": "1", "build": 7}'),
    ]) {
      test(
        'gives null for $name',
        () => expect(AppRelease.parse(source), isNull),
      );
    }

    test('ignores a store link that is not https', () {
      final r = AppRelease.parse(
        '{"version": "1", "build": 7, "apkUrl": "https://a.org/x.apk", '
        '"storeUrl": "market://details?id=x"}',
      )!;
      expect(r.storeUrl, isNull);
    });
  });

  group('noticeFor', () {
    test('a higher build is a new version', () {
      expect(
        noticeFor(_release(build: 7), installedBuild: 6),
        isA<NewVersionNotice>(),
      );
    });

    test('the same or a lower build is nothing', () {
      expect(noticeFor(_release(build: 7), installedBuild: 7), isNull);
      expect(noticeFor(_release(build: 7), installedBuild: 8), isNull);
    });

    test('"Not now" on a build hides it and older ones, not newer ones', () {
      const dismissed = Dismissed(build: 7);
      expect(
        noticeFor(_release(build: 7), installedBuild: 6, dismissed: dismissed),
        isNull,
      );
      expect(
        noticeFor(_release(build: 8), installedBuild: 6, dismissed: dismissed),
        isA<NewVersionNotice>(),
      );
    });

    test('a store link wins, whatever the build', () {
      final notice = noticeFor(
        _release(
          build: 5,
          store: 'https://play.google.com/store/apps/details?id=x',
        ),
        installedBuild: 6,
      );
      expect(notice, isA<OnStoreNotice>());
    });

    test('"Not now" on the store link hides it until the link changes', () {
      const link = 'https://play.google.com/store/apps/details?id=x';
      expect(
        noticeFor(
          _release(store: link),
          installedBuild: 6,
          dismissed: const Dismissed(storeUrl: link),
        ),
        isNull,
      );
      expect(
        noticeFor(
          _release(store: '$link&hl=en'),
          installedBuild: 6,
          dismissed: const Dismissed(storeUrl: link),
        ),
        isA<OnStoreNotice>(),
      );
    });
  });
}
