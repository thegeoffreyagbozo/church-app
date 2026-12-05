import 'package:church_app/features/updates/domain/app_release.dart';
import 'package:content_db/content_db.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/test_app.dart';
import '../../helpers/update_fakes.dart';

final _apk = Uri.parse('https://get.example.org/examplechurch-1.0.1-3.apk');
final _store = Uri.parse('https://play.google.com/store/apps/details?id=x');

void main() {
  late ContentDatabase db;
  setUp(() async => db = await sampleDatabase());
  tearDown(() => db.close());

  testWidgets('a newer build: Download opens its file, Not now hides it', (
    tester,
  ) async {
    final platform = await pumpApp(
      tester,
      db,
      overrides: updates(AppRelease(version: '1.0.1', build: 3, apkUrl: _apk)),
    );

    expect(find.text('A new version of the app is ready.'), findsOneWidget);
    await tester.tap(find.text('Download'));
    expect(platform.launcher.opened.single, _apk);

    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    expect(find.text('A new version of the app is ready.'), findsNothing);
  });

  testWidgets('on Google Play: the button opens the store page', (
    tester,
  ) async {
    final platform = await pumpApp(
      tester,
      db,
      overrides: updates(
        AppRelease(version: '1.0.1', build: 3, apkUrl: _apk, storeUrl: _store),
      ),
    );

    expect(find.textContaining('now on Google Play'), findsOneWidget);
    await tester.tap(find.text('Get it on Google Play'));
    expect(platform.launcher.opened.single, _store);
  });

  testWidgets('no banner without UPDATE_URL', (tester) async {
    await pumpApp(tester, db);
    expect(find.text('A new version of the app is ready.'), findsNothing);
  });
}
