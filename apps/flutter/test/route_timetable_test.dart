import 'package:flutter_test/flutter_test.dart';
import 'package:wonju_bus_flutter/models/bus_models.dart';
import 'package:wonju_bus_flutter/utils/route_timetable.dart';
import 'package:wonju_bus_flutter/data/schedule_directory.dart';
import 'package:wonju_bus_flutter/data/holiday_calendar.dart';

BusData bus(String file) => BusData(
  fileName: file,
  routeInfo: const BusRouteInfo(
    routeNumber: '2',
    origin: 'A',
    destination: 'B',
    firstBusTime: '09:00',
    lastBusTime: '09:00',
    operationCount: '1',
    interval: '-',
  ),
  operationInfo: const [
    BusOperationInfo(
      operationNumber: '1',
      departureTime: '09:00',
      arrivalTime: '10:00',
      departureName: 'A',
      arrivalName: 'B',
      category: '공통',
      note: '',
    ),
  ],
);
void main() {
  setUp(() {
    HolidayCalendar.instance.years['2026'] = {};
  });
  tearDown(() {
    HolidayCalendar.instance.years.clear();
  });
  test(
    'opposite terminal time is a separate departure, not arrival prediction',
    () {
      final trips = routeTimetable([
        bus('wonju-bus-2.json'),
      ], DateTime.parse('2026-10-28T00:00:00+09:00'));
      expect(trips.map((trip) => trip.stop), ['A', 'B']);
      expect(trips.map((trip) => trip.time), ['09:00', '10:00']);
      expect(trips.first.at, DateTime.parse('2026-10-28T09:00:00+09:00'));
    },
  );
  test('selects weekday variant on Friday and holiday variant on Sunday', () {
    final variants = [
      bus('wonju-bus-2(평일).json'),
      bus('wonju-bus-2(일,공휴일).json'),
    ];
    expect(
      routeTimetable(
        variants,
        DateTime.parse('2026-10-30T00:00:00+09:00'),
      ).length,
      2,
    );
    expect(
      routeTimetable(
        variants,
        DateTime.parse('2026-11-01T00:00:00+09:00'),
      ).length,
      2,
    );
    expect(
      routeTimetable(variants, DateTime.parse('2026-10-31T00:00:00+09:00')),
      isEmpty,
    );
  });
  test('directory groups day variants and sorts numbers naturally', () {
    final directory = ScheduleDirectory([
      bus('wonju-bus-2(평일).json'),
      bus('wonju-bus-2(일,공휴일).json'),
    ]);
    expect(directory.findRoutes(' 2 '), ['2']);
    expect(directory.terminals['A'], {'2'});
    expect(['100', '2-1', '10', '2'].toList()..sort(compareRoutes), [
      '2',
      '2-1',
      '10',
      '100',
    ]);
  });
}
