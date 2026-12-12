import 'package:flutter_test/flutter_test.dart';
import 'package:wonju_bus_flutter/data/bus_repository.dart';

/// 정렬된 출발 목록과 당일 운행 여부만 고정해 묶음 계산을 검증한다.
class FixtureRepository extends BusRepository {
  @override
  Future<List<DepartureRecord>> getAllDepartureTimesFromStop(
    String name,
  ) async {
    if (name != 'A') return [];
    return [
      trip('2(평일)', '23:50', 0, from: false),
      trip('2-1', '23:55', 5),
      trip('2(평일)', '23:58', 8),
      trip('2(주말)', '00:00', 10, tomorrow: true),
      trip('10(주말)', '00:01', 11, tomorrow: true),
    ];
  }

  @override
  Future<bool> isRouteOperatingToday(String route) async =>
      route == '2' || route == '2-1';
}

DepartureRecord trip(
  String route,
  String time,
  int minutes, {
  bool from = true,
  bool tomorrow = false,
}) => DepartureRecord(
  routeNumber: route,
  departureTime: time,
  nextDepartureMinutes: minutes,
  category: '공통',
  isFromTerminal: from,
  isNextDay: tomorrow,
);

void main() {
  test('요일별 노선을 합치고 오늘 남은 횟수에서 내일 출발을 제외한다', () async {
    final groups = await FixtureRepository().groupDeparturesByRoute('A');
    expect(groups.keys, ['2', '2-1', '10']);
    expect(groups['2']!.nextDeparture.departureTime, '23:50');
    expect(groups['2']!.remainingCount, 2);
    expect(groups['2']!.operatesToday, isTrue);
    expect(groups['2-1']!.remainingCount, 1);
    expect(groups['10']!.nextDeparture.isNextDay, isTrue);
    expect(groups['10']!.remainingCount, 0);
    expect(groups['10']!.operatesToday, isFalse);
  });

  test('방향을 먼저 거른 뒤 노선별 첫 출발과 남은 횟수를 계산한다', () async {
    final repository = FixtureRepository();
    final forward = await repository.groupDeparturesByRoute(
      'A',
      isFromTerminal: true,
    );
    expect(forward['2']!.nextDeparture.departureTime, '23:58');
    expect(forward['2']!.remainingCount, 1);
    final reverse = await repository.groupDeparturesByRoute(
      'A',
      isFromTerminal: false,
    );
    expect(reverse.keys, ['2']);
    expect(reverse['2']!.nextDeparture.departureTime, '23:50');
    expect(reverse['2']!.remainingCount, 1);
    expect(await repository.groupDeparturesByRoute('없는 종점'), isEmpty);
  });
}
