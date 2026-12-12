import 'package:flutter_test/flutter_test.dart';
import 'package:wonju_bus_flutter/data/holiday_calendar.dart';

/// 실제 공휴일과 무관하게 필수 날짜 두 개와 연속된 날짜로 크기를 맞춘다.
Map<String, dynamic> dates(int count) => {
  '2028-01-01': ['신정'],
  '2028-12-25': ['성탄절'],
  for (var day = 2; day < count; day++)
    DateTime.utc(2028, 1, day).toIso8601String().substring(0, 10): ['시험일'],
};

void main() {
  test('10~100개 경계에서만 연간 달력을 허용한다', () {
    for (final count in [10, 100]) {
      expect(HolidayCalendar.decode(dates(count), 2028), hasLength(count));
    }
    for (final count in [9, 101]) {
      expect(
        () => HolidayCalendar.decode(dates(count), 2028),
        throwsFormatException,
      );
    }
  });

  test('항목 수가 충분해도 필수 날짜가 빠지거나 연도·형식이 다르면 거부한다', () {
    for (final key in ['2028-01-01', '2028-12-25']) {
      final incomplete = dates(11)..remove(key);
      expect(
        () => HolidayCalendar.decode(incomplete, 2028),
        throwsFormatException,
      );
    }
    for (final key in ['2027-12-31', '2028-2-09', '2028-02-30']) {
      final invalid = dates(10)..[key] = ['시험일'];
      expect(
        () => HolidayCalendar.decode(invalid, 2028),
        throwsFormatException,
        reason: key,
      );
    }
  });

  test('윤일의 복수 명칭을 한국 자정부터 다음 자정 직전까지 반환한다', () {
    final leap = dates(10)..['2028-02-29'] = ['첫 이름', '둘째 이름'];
    final calendar = HolidayCalendar();
    calendar.years['2028'] = HolidayCalendar.decode(leap, 2028);
    final start = DateTime.utc(2028, 2, 28, 15);
    final end = DateTime.utc(2028, 2, 29, 15);
    const tick = Duration(milliseconds: 1);
    expect(calendar.names(start.subtract(tick)), isEmpty);
    expect(calendar.names(start), ['첫 이름', '둘째 이름']);
    expect(calendar.names(end.subtract(tick)), ['첫 이름', '둘째 이름']);
    expect(calendar.names(end), isEmpty);
  });

  test('명칭 배열 전체를 검사해 빈 값과 문자열 이외의 값을 거부한다', () {
    for (final names in <Object?>[
      null,
      '시험일',
      [],
      ['유효', '  '],
      ['유효', 1],
    ]) {
      final invalid = dates(10)..['2028-01-02'] = names;
      expect(
        () => HolidayCalendar.decode(invalid, 2028),
        throwsFormatException,
      );
    }
  });
}
