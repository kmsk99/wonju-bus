import '../data/holiday_calendar.dart';
import '../models/bus_models.dart';
import 'schedule.dart';

class TimetableDeparture {
  const TimetableDeparture({
    required this.stop,
    required this.destination,
    required this.time,
    required this.at,
    required this.note,
  });
  final String stop, destination, time, note;
  final DateTime at;
}

/// Both columns of the ITS table are departures from opposite terminals.
List<TimetableDeparture> routeTimetable(List<BusData> variants, DateTime date) {
  final result = <TimetableDeparture>[];
  final seen = <String>{};
  for (final bus in variants) {
    for (final op in bus.operationInfo) {
      if (!operationApplies(bus, op, date)) continue;
      for (final entry in [
        (op.departureName, op.arrivalName, op.departureTime),
        (op.arrivalName, op.departureName, op.arrivalTime),
      ]) {
        final minutes = timeMinutes(entry.$3);
        if (minutes == null || entry.$1.isEmpty || entry.$1 == '-') continue;
        final key = '${entry.$1}|${entry.$2}|$minutes|${op.note}';
        if (!seen.add(key)) continue;
        result.add(
          TimetableDeparture(
            stop: entry.$1,
            destination: entry.$2,
            time: entry.$3,
            at: koreaDayStart(date).add(Duration(minutes: minutes)),
            note: op.note,
          ),
        );
      }
    }
  }
  return result..sort((a, b) => a.at.compareTo(b.at));
}
