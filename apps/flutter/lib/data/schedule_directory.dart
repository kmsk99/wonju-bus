import '../models/bus_models.dart';
import '../utils/day_type_utils.dart';
import '../utils/search.dart';

int compareRoutes(String a, String b) {
  final left = RegExp(
    r'\d+|\D+',
  ).allMatches(a).map((m) => m.group(0)!).toList();
  final right = RegExp(
    r'\d+|\D+',
  ).allMatches(b).map((m) => m.group(0)!).toList();
  for (var i = 0; i < left.length && i < right.length; i++) {
    final x = int.tryParse(left[i]), y = int.tryParse(right[i]);
    final result = x != null && y != null
        ? x.compareTo(y)
        : left[i].compareTo(right[i]);
    if (result != 0) return result;
  }
  return left.length.compareTo(right.length);
}

String routeKey(BusData bus) => parseBusFileName(
  bus.fileName ?? 'wonju-bus-${bus.routeInfo.routeNumber}.json',
).routeNumber;

class ScheduleDirectory {
  ScheduleDirectory(List<BusData> buses) {
    for (final bus in buses) {
      final key = routeKey(bus);
      routes.putIfAbsent(key, () => bus.routeInfo);
      for (final op in bus.operationInfo) {
        for (final name in [op.departureName, op.arrivalName]) {
          if (name.trim().isNotEmpty && name != '-') {
            terminals.putIfAbsent(name, () => <String>{}).add(key);
          }
        }
      }
    }
  }
  final Map<String, BusRouteInfo> routes = {};
  final Map<String, Set<String>> terminals = {};

  /// 번호나 기점·종점 이름으로 노선을 찾는다. 정확 → 접두 → 포함, 같으면 번호 순.
  List<String> findRoutes(String query) {
    if (normalizeQuery(query).isEmpty) {
      return routes.keys.toList()..sort(compareRoutes);
    }
    final tiers = <String, int>{};
    routes.forEach((key, info) {
      final tier = routeTier(query, key, [info.origin, info.destination]);
      if (tier != null) tiers[key] = tier;
    });
    return tiers.keys.toList()..sort((a, b) {
      final byTier = tiers[a]!.compareTo(tiers[b]!);
      return byTier != 0 ? byTier : compareRoutes(a, b);
    });
  }

  /// 종점 이름·초성·별칭으로 찾는다. 정확 → 접두 → 포함, 같으면 연결 노선이 많은 순.
  List<String> findTerminals(String query) {
    final tiers = <String, int>{};
    if (normalizeQuery(query).isEmpty) {
      for (final name in terminals.keys) {
        tiers[name] = 0;
      }
    } else {
      for (final name in terminals.keys) {
        final tier = terminalTier(query, name);
        if (tier != null) tiers[name] = tier;
      }
    }
    return tiers.keys.toList()..sort((a, b) {
      final byTier = tiers[a]!.compareTo(tiers[b]!);
      if (byTier != 0) return byTier;
      final byCount = terminals[b]!.length.compareTo(terminals[a]!.length);
      return byCount != 0 ? byCount : a.compareTo(b);
    });
  }

  /// 결과가 없을 때 보여 줄 가까운 노선·종점 후보.
  ({List<String> routes, List<String> stops}) suggestions(
    String query, {
    int limit = 5,
  }) {
    final routeNames = {
      for (final entry in routes.entries)
        entry.key: [entry.key, entry.value.origin, entry.value.destination],
    };
    final byRoute = <(String, double)>[
      for (final entry in routeNames.entries)
        (
          entry.key,
          entry.value
              .map((name) => similarity(query, name))
              .reduce((a, b) => a > b ? a : b),
        ),
    ].where((e) => e.$2 >= 0.4).toList()..sort((a, b) => b.$2.compareTo(a.$2));
    final stops = closestMatches(query, terminals.keys, limit: limit);
    return (
      routes: byRoute.take(limit).map((e) => e.$1).toList(),
      stops: stops,
    );
  }

  /// 연결 노선이 많은 종점 몇 곳.
  List<String> popularTerminals([int limit = 5]) =>
      (terminals.keys.toList()..sort((a, b) {
            final byCount = terminals[b]!.length.compareTo(
              terminals[a]!.length,
            );
            return byCount != 0 ? byCount : a.compareTo(b);
          }))
          .take(limit)
          .toList();
}

/// 순환 노선(기점=종점)은 "○○ 순환", 빈 종점("-")은 숨긴다.
String routeEndsLabel(BusRouteInfo? info) {
  if (info == null) return '';
  bool valid(String v) => v.trim().isNotEmpty && v.trim() != '-';
  final origin = valid(info.origin) ? info.origin.trim() : '';
  final destination = valid(info.destination) ? info.destination.trim() : '';
  if (origin.isEmpty) return destination;
  if (destination.isEmpty) return origin;
  return origin == destination ? '$origin 순환' : '$origin – $destination';
}
