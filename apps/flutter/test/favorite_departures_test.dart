import 'package:flutter_test/flutter_test.dart';
import 'package:wonju_bus_flutter/data/holiday_calendar.dart';
import 'package:wonju_bus_flutter/data/schedule_directory.dart';
import 'package:wonju_bus_flutter/models/bus_models.dart';
import 'package:wonju_bus_flutter/utils/favorite_departures.dart';

BusData service(
  String route,
  String time, {
  String reverse = '-',
  String origin = 'A',
  String from = 'A',
  String to = 'B',
  String note = '',
}) => BusData.fromJson({
  'routeInfo': {'routeNumber': route, 'origin': origin, 'destination': to},
  'operationInfo': [
    {
      'operationNumber': '1',
      'departureName': from,
      'departureTime': time,
      'arrivalName': to,
      'arrivalTime': reverse,
      'note': note,
    },
  ],
})..fileName = 'wonju-bus-$route.json';

void main() {
  final now = DateTime.parse('2026-10-30T23:58:00+09:00'); // 금요일

  setUp(() {
    HolidayCalendar.instance.years['2026'] = {};
  });
  tearDown(() {
    HolidayCalendar.instance.years.remove('2026');
  });

  test('저장한 반대 종점에서 정각 출발을 포함하고 자정부터 토요일 표를 쓴다', () {
    final buses = [
      service('2(토요일)', '08:00', reverse: '0:05', note: '시장 경유'),
      service('2(평일)', '23:59', reverse: '23:58'),
      service('20', '23:58', reverse: '23:59'),
    ];
    final directory = ScheduleDirectory(buses);
    final result = routeFavoriteDepartures(buses, directory, '2', 'B', now);
    expect(result.stop, 'B');
    expect(
      result.departures.map((d) => (d.route, d.stop, d.destination, d.time)),
      [('2', 'B', 'A', '23:58'), ('2', 'B', 'A', '0:05')],
    );
    expect(result.departures.last.at, DateTime.utc(2026, 10, 30, 15, 5));
    expect(result.departures.last.note, '시장 경유');

    final after = now.add(const Duration(seconds: 1));
    final later = routeFavoriteDepartures(buses, directory, '2', 'B', after);
    expect(later.departures.single.time, '0:05');
  });

  test('사라진 종점은 기점으로, 기점도 없으면 첫 유효 종점으로 대체한다', () {
    final buses = [
      service('2', '09:00', origin: 'B', reverse: '10:00'),
      service('3', '-', origin: '옛 기점', from: '-', reverse: '11:00'),
    ];
    final directory = ScheduleDirectory(buses);
    final saved = routeFavoriteDepartures(buses, directory, '2', 'C', now);
    expect(saved.stop, 'B');
    expect(saved.departures.single.time, '10:00');
    final initial = routeFavoriteDepartures(buses, directory, '3', null, now);
    expect(initial.stop, 'B');
    expect(initial.departures.single.time, '11:00');
  });

  test('없는 노선·무효 종점과 모레에만 운행하는 노선을 구별한다', () {
    final buses = [
      service('2', '23:59', from: ' ', to: '-'),
      service('3(일요일)', '06:00'),
    ];
    final directory = ScheduleDirectory(buses);
    for (final route in ['없는 노선', '2', '3']) {
      final result = routeFavoriteDepartures(buses, directory, route, 'A', now);
      expect(result.stop, route == '3' ? 'A' : null);
      expect(result.departures, isEmpty);
    }
    expect(stopFavoriteDepartures(buses, directory, 'C', now), isEmpty);
  });

  test('종점에서 양방향 출발을 노선과 무관하게 정렬한 뒤 개수를 제한한다', () {
    final buses = [
      service('10', '00:10'),
      service('2', '00:05'),
      service('3', '순환', from: 'B', to: 'A', reverse: '23:59'),
      service('4', '00:01', note: '토요일 미운행'),
      service('5', '24:00'),
    ];
    final directory = ScheduleDirectory(buses);
    final departures = stopFavoriteDepartures(buses, directory, 'A', now);
    expect(departures.map((d) => (d.route, d.time)), [
      ('3', '23:59'),
      ('2', '00:05'),
      ('10', '00:10'),
    ]);
    expect(
      stopFavoriteDepartures(buses, directory, 'A', now, limit: 1).single.route,
      '3',
    );
    expect(
      stopFavoriteDepartures(buses, directory, 'A', now, limit: 0),
      isEmpty,
    );
  });
}
