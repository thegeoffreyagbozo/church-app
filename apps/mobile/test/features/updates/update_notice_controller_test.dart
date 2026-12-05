import 'package:church_app/core/config/church_config.dart';
import 'package:church_app/core/database/content_providers.dart';
import 'package:church_app/core/platform/platform_services.dart';
import 'package:church_app/features/updates/data/release_source.dart';
import 'package:church_app/features/updates/data/update_providers.dart';
import 'package:church_app/features/updates/domain/app_release.dart';
import 'package:church_app/features/updates/domain/update_notice.dart';
import 'package:content_db/content_db.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeReleaseSource implements ReleaseSource {
  FakeReleaseSource(this.release);
  AppRelease? release;
  var calls = 0;

  @override
  Future<AppRelease?> fetch(Uri url) async {
    calls++;
    return release;
  }
}

AppRelease release(int build, {String? store}) => AppRelease(
  version: '1.0.$build',
  build: build,
  apkUrl: Uri.parse('https://get.example.org/a-$build.apk'),
  storeUrl: store == null ? null : Uri.parse(store),
);

void main() {
  late ContentDatabase db;
  late FakeReleaseSource source;
  late DateTime now;

  setUp(() {
    db = ContentDatabase(NativeDatabase.memory());
    source = FakeReleaseSource(release(3));
    now = DateTime.utc(2026, 12, 6, 9);
  });
  tearDown(() => db.close());

  /// A fresh app launch on the same phone (same database).
  ProviderContainer launch({
    InstallInfo install = const InstallInfo(
      build: 2,
      fromPlay: false,
      android: true,
    ),
    bool configured = true,
  }) {
    final c = ProviderContainer(
      overrides: [
        contentDatabaseProvider.overrideWithValue(db),
        churchConfigProvider.overrideWithValue(
          ChurchConfig(
            updateUrl: configured
                ? Uri.parse('https://get.example.org/version.json')
                : null,
          ),
        ),
        installInfoProvider.overrideWith((ref) async => install),
        releaseSourceProvider.overrideWithValue(source),
        clockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  Future<UpdateNotice?> checked(ProviderContainer c) async {
    await c.read(updateNoticeProvider.notifier).check();
    return c.read(updateNoticeProvider);
  }

  test('a newer build shows the new version notice', () async {
    expect(await checked(launch()), isA<NewVersionNotice>());
  });

  test('no UPDATE_URL: never checks', () async {
    expect(await checked(launch(configured: false)), isNull);
    expect(source.calls, 0);
  });

  test('installed from Google Play: never checks', () async {
    final c = launch(
      install: const InstallInfo(build: 2, fromPlay: true, android: true),
    );
    expect(await checked(c), isNull);
    expect(source.calls, 0);
  });

  test('not Android: never checks', () async {
    final c = launch(
      install: const InstallInfo(build: 2, fromPlay: false, android: false),
    );
    expect(await checked(c), isNull);
    expect(source.calls, 0);
  });

  test(
    'a relaunch within a day shows the cached notice without fetching',
    () async {
      await checked(launch());
      now = now.add(const Duration(hours: 5));
      expect(await checked(launch()), isA<NewVersionNotice>());
      expect(source.calls, 1);
    },
  );

  test('after a day it fetches again', () async {
    await checked(launch());
    now = now.add(const Duration(hours: 25));
    source.release = release(4);
    final notice = await checked(launch());
    expect(source.calls, 2);
    expect((notice! as NewVersionNotice).release.build, 4);
  });

  test('a failed read shows nothing and is tried again at once', () async {
    source.release = null;
    expect(await checked(launch()), isNull);
    source.release = release(3);
    expect(await checked(launch()), isA<NewVersionNotice>());
    expect(source.calls, 2);
  });

  test('"Not now" lasts across launches until a higher build', () async {
    final first = launch();
    await checked(first);
    await first.read(updateNoticeProvider.notifier).dismiss();
    expect(first.read(updateNoticeProvider), isNull);

    now = now.add(const Duration(hours: 25));
    expect(await checked(launch()), isNull);

    now = now.add(const Duration(hours: 25));
    source.release = release(4);
    expect(await checked(launch()), isA<NewVersionNotice>());
  });

  test(
    'a store link shows the Google Play notice; "Not now" hides it',
    () async {
      source.release = release(
        3,
        store: 'https://play.google.com/store/apps/details?id=x',
      );
      final c = launch();
      expect(await checked(c), isA<OnStoreNotice>());
      await c.read(updateNoticeProvider.notifier).dismiss();
      now = now.add(const Duration(hours: 25));
      expect(await checked(launch()), isNull);
    },
  );

  test('once updated, the cached release shows nothing', () async {
    await checked(launch());
    final updated = launch(
      install: const InstallInfo(build: 3, fromPlay: false, android: true),
    );
    expect(await checked(updated), isNull);
  });
}
