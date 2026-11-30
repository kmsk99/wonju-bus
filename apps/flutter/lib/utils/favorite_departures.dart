import '../data/holiday_calendar.dart';
import '../data/schedule_directory.dart';
import '../models/bus_models.dart';
import 'route_timetable.dart';

/// 홈 즐겨찾기 카드에 보여 줄 다음 출발.
class UpcomingDeparture {
  const UpcomingDeparture({
    required this.route,
    required this.stop,
    required this.destination,
    required this.time,
    required this.at,
    required this.note,
  });
  final String route, stop, destination, time, note;
  final DateTime at;
}

List<UpcomingDeparture> _upcoming(
  List<BusData> variants,
  String route,
  DateTime now, {
  String? stop,
  int days = 2,
}) {
  final result = <UpcomingDeparture>[];
  for (var offset = 0; offset < days; offset++) {
    final date = koreaDayStart(now).add(Duration(days: offset));
    for (final d in routeTimetable(variants, date)) {
      if ((stop != null && d.stop != stop) || d.at.isBefore(now)) continue;
      result.add(
        UpcomingDeparture(
          route: route,
          stop: d.stop,
          destination: d.destination,
          time: d.time,
          at: d.at,
          note: d.note,
        ),
      );
    }
  }
  return result;
}

/// 즐겨찾기한 노선의 다음 출발(오늘 남은 것 뒤에 내일 것). 기억한 종점이
/// 없거나 사라졌으면 기점으로 대신한다.
({String? stop, List<UpcomingDeparture> departures}) routeFavoriteDepartures(
  List<BusData> buses,
  ScheduleDirectory directory,
  String route,
  String? savedStop,
  DateTime now, {
  int limit = 3,
}) {
  final stops = <String>{
    for (final bus in buses)
      if (routeKey(bus) == route)
        for (final op in bus.operationInfo) ...[
          op.departureName,
          op.arrivalName,
        ],
  }.where((name) => name.trim().isNotEmpty && name != '-').toList();
  final origin = directory.routes[route]?.origin;
  final stop = stops.contains(savedStop)
      ? savedStop
      : stops.contains(origin)
      ? origin
      : (stops.isEmpty ? null : stops.first);
  if (stop == null) return (stop: null, departures: const []);
  final variants = buses.where((bus) => routeKey(bus) == route).toList();
  final all = _upcoming(variants, route, now, stop: stop);
  return (stop: stop, departures: all.take(limit).toList());
}

/// 즐겨찾기한 종점에서 가장 빨리 떠나는 출발(노선 무관).
List<UpcomingDeparture> stopFavoriteDepartures(
  List<BusData> buses,
  ScheduleDirectory directory,
  String stop,
  DateTime now, {
  int limit = 3,
}) {
  final result = <UpcomingDeparture>[];
  for (final route in directory.terminals[stop] ?? <String>{}) {
    final variants = buses.where((bus) => routeKey(bus) == route).toList();
    result.addAll(_upcoming(variants, route, now, stop: stop).take(limit));
  }
  result.sort((a, b) => a.at.compareTo(b.at));
  return result.take(limit).toList();
}
