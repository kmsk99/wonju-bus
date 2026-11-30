import 'package:flutter_test/flutter_test.dart';
import 'package:wonju_bus_flutter/data/holiday_calendar.dart';
import 'package:wonju_bus_flutter/utils/time_format.dart';

DateTime kst(String iso) => DateTime.parse('$iso+09:00');

void main() {
  setUp(() {
    HolidayCalendar.instance.years['2026'] = {
      '2026-12-25': ['기독탄신일'],
    };
  });
  tearDown(() => HolidayCalendar.instance.years.clear());

  group('남은 시간 경계', () {
    final now = kst('2026-11-30T10:00:00');
    String at(Duration d) => relativeDeparture(now.add(d), now);
    test('1분 미만은 곧 출발', () {
      expect(at(Duration.zero), '곧 출발');
      expect(at(const Duration(seconds: 59)), '곧 출발');
      expect(at(const Duration(seconds: -5)), '곧 출발');
    });
    test('1~59분은 N분 후', () {
      expect(at(const Duration(seconds: 60)), '1분 후');
      expect(at(const Duration(minutes: 26)), '26분 후');
      expect(at(const Duration(minutes: 59, seconds: 59)), '59분 후');
    });
    test('1시간~3시간 미만은 H시간 M분 후', () {
      expect(at(const Duration(minutes: 60)), '1시간 후');
      expect(at(const Duration(minutes: 61)), '1시간 1분 후');
      expect(at(const Duration(minutes: 179, seconds: 59)), '2시간 59분 후');
    });
    test('3시간 이상은 시각만', () {
      expect(at(const Duration(minutes: 180)), '오후 1:00 출발');
      expect(relativeDeparture(kst('2026-11-30T21:20:00'), now), '오후 9:20 출발');
      expect(relativeDeparture(kst('2026-11-30T12:00:00'), now), '2시간 후');
      expect(relativeDeparture(kst('2026-11-30T13:00:00'), now), '오후 1:00 출발');
      expect(relativeDeparture(kst('2026-11-30T13:05:00'), now), '오후 1:05 출발');
    });
    test('다음 날이면 내일을 붙인다', () {
      final late = kst('2026-11-30T23:30:00');
      expect(
        relativeDeparture(kst('2026-12-01T06:00:00'), late),
        '내일 오전 6:00 출발',
      );
    });
    test('3시간 미만만 짧은 표기', () {
      expect(shortRelative(now.add(const Duration(minutes: 5)), now), '5분 후');
      expect(shortRelative(now.add(const Duration(minutes: 200)), now), isNull);
    });
  });

  group('날짜·운행 구분 라벨', () {
    test('평일', () {
      expect(
        dayLabel(kst('2026-11-30T00:00:00'), dayOffset: 0),
        '오늘 · 11월 30일 (월) · 평일 시간표',
      );
      expect(
        dayLabel(kst('2026-12-01T00:00:00'), dayOffset: 1),
        '내일 · 12월 1일 (화) · 평일 시간표',
      );
    });
    test('토요일·일요일·공휴일', () {
      expect(
        dayLabel(kst('2026-12-05T00:00:00'), dayOffset: 0),
        '오늘 · 12월 5일 (토) · 토요일 시간표',
      );
      expect(
        dayLabel(kst('2026-12-06T00:00:00'), dayOffset: 1),
        '내일 · 12월 6일 (일) · 일요일·공휴일 시간표',
      );
      expect(
        dayLabel(kst('2026-12-25T00:00:00'), dayOffset: 0),
        '오늘 · 12월 25일 (금) · 일요일·공휴일 시간표',
      );
    });
    test('공휴일 정보를 모르는 해에는 운행 구분을 지어내지 않는다', () {
      HolidayCalendar.instance.years.clear();
      expect(
        dayLabel(kst('2026-11-30T00:00:00'), dayOffset: 0),
        '오늘 · 11월 30일 (월)',
      );
    });
  });

  test('데이터 확인 10일 경과 판정', () {
    final now = kst('2026-11-30T12:00:00');
    expect(isScheduleStale(kst('2026-11-20T12:00:00'), now), isFalse);
    expect(isScheduleStale(kst('2026-11-19T11:00:00'), now), isTrue);
    expect(isScheduleStale(null, now), isFalse);
    expect(monthDay(kst('2026-11-16T09:00:00')), '11/16');
  });

  test('시간표 행 통합 라벨', () {
    expect(
      departureSemantics(time: '11:36', stop: '관설동종점', relative: '26분 후'),
      '11시 36분 관설동종점 출발, 26분 후',
    );
    expect(
      departureSemantics(time: '11:00', stop: '관설동종점', past: true),
      '11시 정각 관설동종점 출발, 출발 시각 지남',
    );
  });
}
