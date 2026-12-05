import 'package:church_app/core/config/church_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('only an https UPDATE_URL turns the update check on', () {
    expect(
      parseUpdateUrl('https://get.example.org/version.json')?.host,
      'get.example.org',
    );
    expect(parseUpdateUrl(''), isNull);
    expect(parseUpdateUrl('http://get.example.org/version.json'), isNull);
    expect(parseUpdateUrl('get.example.org/version.json'), isNull);
  });
}
