import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wonju_bus_flutter/data/schedule_source.dart';

String snapshot(String number) => jsonEncode({
  'wonju-bus-$number.json': {
    'routeInfo': {
      'routeNumber': number,
      'origin': 'A',
      'destination': 'B',
      'firstBusTime': '09:00',
      'lastBusTime': '09:00',
      'operationCount': '1',
      'interval': '-',
    },
    'operationInfo': [
      {
        'operationNumber': '1',
        'departureTime': '09:00',
        'arrivalTime': '-',
        'departureName': 'A',
        'arrivalName': 'B',
        'category': '공통',
        'note': '',
      },
    ],
  },
});
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test('online snapshot is cached and used offline', () async {
    final online = ScheduleSource(
      client: MockClient((request) async {
        expect(request.url.path, '/api/schedules');
        return http.Response(
          snapshot('2'),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
      loadBundled: () async => snapshot('1'),
    );
    expect((await online.load()).keys, ['wonju-bus-2.json']);
    final offline = ScheduleSource(
      client: MockClient((_) async => throw Exception('offline')),
      loadBundled: () async => snapshot('1'),
    );
    expect((await offline.load()).keys, ['wonju-bus-2.json']);
  });
  test('invalid response preserves last good cache', () async {
    final prefs = await SharedPreferences.getInstance();
    const key =
        'bus_snapshot_v1:https://wonju-bus-mason.vercel.app/api/schedules';
    await prefs.setString(key, snapshot('2'));
    final source = ScheduleSource(
      client: MockClient((_) async => http.Response('{}', 200)),
      loadBundled: () async => snapshot('1'),
    );
    expect((await source.load()).keys, ['wonju-bus-2.json']);
    expect(prefs.getString(key), snapshot('2'));
  });
  test('corrupt cache falls back to bundled schedules', () async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'bus_snapshot_v1:https://wonju-bus-mason.vercel.app/api/schedules',
      '{bad',
    );
    final source = ScheduleSource(
      client: MockClient((_) async => http.Response('down', 503)),
      loadBundled: () async => snapshot('1'),
    );
    expect((await source.load()).keys, ['wonju-bus-1.json']);
  });
  test(
    'offline cache keeps source verification date rather than pretending to be current',
    () async {
      final online = ScheduleSource(
        client: MockClient(
          (_) async => http.Response(
            snapshot('2'),
            200,
            headers: {
              'content-type': 'application/json; charset=utf-8',
              'x-schedule-checked-at': '2026-10-28T00:00:00Z',
            },
          ),
        ),
      );
      final result = await online.loadResult();
      expect(result.origin, ScheduleOrigin.online);
      final cached = await ScheduleSource(
        client: MockClient((_) async => throw Exception('offline')),
      ).loadResult();
      expect(cached.origin, ScheduleOrigin.cache);
      expect(cached.checkedAt, DateTime.parse('2026-10-28T00:00:00Z'));
    },
  );
  test('rejects empty or malformed schedules', () {
    expect(() => ScheduleSource.decode('{}'), throwsFormatException);
    expect(
      () => ScheduleSource.decode(
        '{"wonju-bus-1.json":{"routeInfo":{"routeNumber":"1"},"operationInfo":[7]}}',
      ),
      throwsFormatException,
    );
  });
}
