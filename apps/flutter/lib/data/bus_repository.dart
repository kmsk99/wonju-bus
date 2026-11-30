import 'schedule_source.dart';
import 'schedule_directory.dart';
import 'holiday_calendar.dart';
import '../models/bus_models.dart';
import '../utils/day_type_utils.dart';
import '../utils/schedule.dart';
export '../utils/schedule.dart' show DepartureRecord;

/// High-level summary for departure cards grouped by route.
class GroupedDeparture {
  GroupedDeparture({
    required this.nextDeparture,
    required this.remainingCount,
    required this.operatesToday,
  });

  final DepartureRecord nextDeparture;
  final int remainingCount;
  final bool operatesToday;
}

class BusRepository {
  BusRepository({
    ScheduleSource Function()? createSource,
    Future<void> Function()? loadHolidays,
  }) : _createSource = createSource ?? ScheduleSource.new,
       _loadHolidays = loadHolidays ?? (() => HolidayCalendar.instance.load());
  static final instance = BusRepository();
  final ScheduleSource Function() _createSource;
  final Future<void> Function() _loadHolidays;
  ScheduleResult? lastResult;
  Future<void> refresh() async {
    if (_pending != null) await _pending;
    _loadedAt = null;
    await loadAllBusData();
  }

  Future<List<BusData>> loadRouteVariants(String route) async =>
      (await loadAllBusData())
          .where(
            (bus) =>
                routeKey(bus) == route || bus.routeInfo.routeNumber == route,
          )
          .toList();
  List<BusData> _buses = [];
  DateTime? _loadedAt;
  Future<void>? _pending;
  final Map<String, int> _counts = {};

  Future<void> _ensureSchedules() async {
    if (_buses.isNotEmpty &&
        _loadedAt != null &&
        DateTime.now().difference(_loadedAt!).inMinutes < 5) {
      return;
    }
    if (_pending != null) return _pending;
    _pending = () async {
      final result = await _createSource().loadResult();
      final snapshot = result.snapshot;
      lastResult = result;
      _buses = snapshot.entries
          .map(
            (entry) =>
                BusData.fromJson(entry.value as Map<String, dynamic>)
                  ..fileName = entry.key,
          )
          .toList();
      _loadedAt = DateTime.now();
    }();
    try {
      await _pending;
    } finally {
      _pending = null;
    }
  }

  Future<List<BusData>> loadAllBusData() async {
    await Future.wait([_loadHolidays(), _ensureSchedules()]);
    final now = DateTime.now();
    for (final bus in _buses) {
      bus.operatesToday = operatesOn(bus, now);
    }
    return _buses;
  }

  Future<BusData?> loadBusData(String routeNumber) async {
    final buses = await loadAllBusData();
    for (final bus in buses) {
      if (bus.routeInfo.routeNumber == routeNumber) return bus;
    }
    final variants = buses
        .where(
          (bus) => parseBusFileName(bus.fileName!).routeNumber == routeNumber,
        )
        .toList();
    if (variants.isEmpty) return null;
    return variants.firstWhere(
      (bus) => bus.operatesToday == true,
      orElse: () => variants.first,
    );
  }

  Future<bool> isRouteOperatingToday(String route) async =>
      (await loadRouteVariants(
        route,
      )).any((bus) => operatesOn(bus, DateTime.now()));
  Future<List<String>> loadTerminals() async {
    final buses = await loadAllBusData();
    final routes = <String, Set<String>>{};
    for (final bus in buses) {
      for (final op in bus.operationInfo) {
        for (final name in [op.departureName, op.arrivalName]) {
          if (name.trim().isEmpty || name == '-') continue;
          routes
              .putIfAbsent(name, () => {})
              .add(parseBusFileName(bus.fileName!).routeNumber);
        }
      }
    }
    _counts.clear();
    routes.forEach((name, set) => _counts[name] = set.length);
    return routes.keys.toList()
      ..sort((a, b) => _counts[b]!.compareTo(_counts[a]!));
  }

  int getRouteCountForTerminal(String name) => _counts[name] ?? 0;
  Future<List<String>> loadRoutesByTerminal(String name) async =>
      (await loadAllBusData())
          .where(
            (bus) => bus.operationInfo.any((op) => op.departureName == name),
          )
          .map((bus) => routeKey(bus))
          .toSet()
          .toList();
  Future<List<String>> loadRoutesToTerminal(String name) async =>
      (await loadAllBusData())
          .where((bus) => bus.operationInfo.any((op) => op.arrivalName == name))
          .map((bus) => routeKey(bus))
          .toSet()
          .toList();
  Future<List<DepartureRecord>> getAllDepartureTimesFromStop(
    String name,
  ) async => departuresFromStop(await loadAllBusData(), name, DateTime.now());
  Future<Map<String, GroupedDeparture>> groupDeparturesByRoute(
    String name, {
    bool? isFromTerminal,
  }) async {
    final departures = (await getAllDepartureTimesFromStop(name))
        .where(
          (d) => isFromTerminal == null || d.isFromTerminal == isFromTerminal,
        )
        .toList();
    final grouped = <String, GroupedDeparture>{};
    String canonical(DepartureRecord d) =>
        parseBusFileName('wonju-bus-${d.routeNumber}.json').routeNumber;
    for (final route in departures.map(canonical).toSet()) {
      final items = departures.where((d) => canonical(d) == route).toList();
      grouped[route] = GroupedDeparture(
        nextDeparture: items.first,
        remainingCount: items.where((d) => !d.isNextDay).length,
        operatesToday: await isRouteOperatingToday(route),
      );
    }
    return grouped;
  }
}
