import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wonju_bus_flutter/data/favorites.dart';

void main() {
  test('v1(종류·이름만) 즐겨찾기를 v2로 옮기고 v1도 남긴다', () async {
    SharedPreferences.setMockInitialValues({
      'favorites.v1': [
        jsonEncode(['route', '2']),
        jsonEncode(['stop', '관설동종점']),
        'not json',
        jsonEncode(['bus', 'x']),
      ],
    });
    final favorites = Favorites();
    await favorites.load();
    expect(favorites.entries.map((e) => e.kind), ['route', 'stop']);
    expect(favorites.contains('route', '2'), isTrue);
    expect(favorites.lastStop('2'), isNull);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList('favorites.v2'), hasLength(2));
    expect(prefs.getStringList('favorites.v1'), hasLength(4));
  });

  test('노선은 마지막으로 본 출발 종점을 저장하고 다시 불러온다', () async {
    SharedPreferences.setMockInitialValues({
      'favorites.v1': [
        jsonEncode(['route', '2']),
      ],
    });
    final favorites = Favorites();
    await favorites.rememberStop('2', '횡성');
    expect(favorites.lastStop('2'), '횡성');
    // 즐겨찾기가 아닌 노선은 저장하지 않는다.
    await favorites.rememberStop('9', '문막읍');
    expect(favorites.contains('route', '9'), isFalse);
    final reloaded = Favorites();
    await reloaded.load();
    expect(reloaded.lastStop('2'), '횡성');
  });

  test('v2가 있으면 v1보다 우선하고 종점 즐겨찾기에는 출발 종점을 붙이지 않는다', () async {
    SharedPreferences.setMockInitialValues({
      'favorites.v1': [
        jsonEncode(['route', 'old']),
      ],
      'favorites.v2': [
        jsonEncode(['route', '2', '관설동종점']),
      ],
    });
    final favorites = Favorites();
    await favorites.load();
    expect(favorites.contains('route', 'old'), isFalse);
    expect(favorites.lastStop('2'), '관설동종점');
    await favorites.toggle('stop', '횡성', stop: '무시');
    expect(favorites.entries.last.stop, isNull);
    await favorites.toggle('route', '3', stop: '장양리');
    expect(favorites.lastStop('3'), '장양리');
  });
}
