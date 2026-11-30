import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wonju_bus_flutter/data/favorites.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test('rapid saves preserve both items and persist after reload', () async {
    final saved = Favorites();
    await Future.wait([
      saved.toggle('route', '2'),
      saved.toggle('stop', '관설동'),
    ]);
    final reloaded = Favorites();
    await reloaded.load();
    expect(reloaded.contains('route', '2'), isTrue);
    expect(reloaded.contains('stop', '관설동'), isTrue);
    await Future.wait([
      reloaded.toggle('route', '2'),
      reloaded.toggle('route', '2'),
    ]);
    expect(reloaded.contains('route', '2'), isTrue);
  });
}
