import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:wonju_bus_flutter/data/schedule_directory.dart';
import 'package:wonju_bus_flutter/models/bus_models.dart';
import 'package:wonju_bus_flutter/utils/search.dart';

/// 실제로 앱에 내장된 시간표로 검색 규칙을 확인한다.
ScheduleDirectory realDirectory() {
  final raw =
      jsonDecode(File('assets/data/snapshot.json').readAsStringSync())
          as Map<String, dynamic>;
  return ScheduleDirectory([
    for (final entry in raw.entries)
      BusData.fromJson(entry.value as Map<String, dynamic>)
        ..fileName = entry.key,
  ]);
}

void main() {
  group('normalizeQuery', () {
    test('공백·대소문자·번/버스 제거', () {
      expect(normalizeQuery(' 2 번 '), '2');
      expect(normalizeQuery('2번'), '2');
      expect(normalizeQuery('2-1번'), '2-1');
      expect(normalizeQuery('A 버스'), 'a');
      expect(normalizeQuery('버스 2'), '2');
    });
    test('하이픈류와 전각 숫자', () {
      for (final dash in ['‐', '‒', '–', '—', '―', '－']) {
        expect(normalizeQuery('2${dash}1'), '2-1', reason: dash);
      }
      expect(normalizeQuery('２－１번'), '2-1');
    });
    test('터미널 별칭', () {
      for (final alias in ['버스터미널', '시외버스터미널', '고속버스터미널', '버스 터미널']) {
        expect(normalizeQuery(alias), '터미널', reason: alias);
      }
    });
    test('초성 판별', () {
      expect(choseongOf('관설동종점'), 'ㄱㅅㄷㅈㅈ');
      expect(isChoseongQuery('ㄱㅅㄷ'), isTrue);
      expect(isChoseongQuery('ㄱ설동'), isFalse);
    });
  });

  group('내장 시간표 검색', () {
    final directory = realDirectory();
    test('"2번" → 2번 노선이 맨 앞', () {
      final routes = directory.findRoutes('2번');
      expect(routes.first, '2');
      expect(directory.findRoutes('２번').first, '2');
    });
    test('"2-1번"·전각 하이픈 → 2-1', () {
      expect(directory.findRoutes('2-1번').first, '2-1');
      expect(directory.findRoutes('2–1').first, '2-1');
    });
    test('정확 → 접두 → 포함 순서, 같으면 번호 순', () {
      final routes = directory.findRoutes('1');
      final tiers = [
        for (final r in routes)
          matchTier('1', normalizeQuery(r, aliases: false))!,
      ];
      expect([...tiers]..sort(), tiers);
      final prefix = routes.where((r) => r.startsWith('1')).toList();
      expect(prefix, [...prefix]..sort(compareRoutes));
    });
    test('"횡성" → 횡성 방면 노선과 종점', () {
      expect(directory.findRoutes('횡성'), containsAll(['2', '2-1']));
      expect(directory.findTerminals('횡성').first, '횡성');
    });
    test('종점 접미사 없이도 일치', () {
      expect(directory.findTerminals('관설동').first, '관설동종점');
      expect(directory.findTerminals('장양리'), contains('장양리시내버스공영정류장'));
      expect(directory.findTerminals('관설동종점'), contains('관설동종점'));
    });
    test('초성 "ㄱㅅㄷ" → 관설동종점', () {
      expect(directory.findTerminals('ㄱㅅㄷ'), contains('관설동종점'));
    });
    test('"버스터미널" → 터미널', () {
      expect(directory.findTerminals('버스터미널'), contains('터미널'));
      expect(directory.findTerminals('시외버스터미널'), contains('터미널'));
    });
    test('없는 별칭은 만들지 않는다', () {
      expect(directory.findTerminals('원주역'), isEmpty);
      expect(directory.findTerminals('시청'), isEmpty);
    });
    test('0건이면 가까운 후보와 자주 찾는 종점', () {
      expect(directory.findRoutes('횡썽'), isEmpty);
      final near = directory.suggestions('횡썽');
      expect(near.stops, contains('횡성'));
      expect(near.stops.length, lessThanOrEqualTo(5));
      final popular = directory.popularTerminals(5);
      expect(popular.length, 5);
      expect(popular.take(2), containsAll(['관설동종점', '장양리시내버스공영정류장']));
    });
    test('순환 노선과 빈 종점 표기', () {
      expect(routeEndsLabel(directory.routes['16']), '장양리시내버스공영정류장 순환');
      expect(routeEndsLabel(directory.routes['2']), '관설동종점 – 횡성');
      const dash = BusRouteInfo(
        routeNumber: 'x',
        origin: 'A',
        destination: '-',
        firstBusTime: '-',
        lastBusTime: '-',
        operationCount: '-',
        interval: '-',
      );
      expect(routeEndsLabel(dash), 'A');
      expect(routeEndsLabel(dash), isNot(contains('-')));
    });
  });
}
