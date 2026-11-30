import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wonju_bus_flutter/utils/ko_text.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wonju_bus_flutter/data/bus_repository.dart';
import 'package:wonju_bus_flutter/data/schedule_source.dart';
import 'package:wonju_bus_flutter/features/home/home_screen.dart';

const data = {
  'wonju-bus-2.json': {
    'routeInfo': {
      'routeNumber': '2',
      'origin': '관설동',
      'destination': '장양리',
      'firstBusTime': '06:00',
      'lastBusTime': '22:00',
      'operationCount': '10',
      'interval': '30',
    },
    'operationInfo': [
      {
        'operationNumber': '1',
        'departureTime': '06:00',
        'arrivalTime': '07:00',
        'departureName': '관설동',
        'arrivalName': '장양리',
        'category': '공통',
        'note': '',
      },
    ],
  },
};
BusRepository repository() => BusRepository(
  createSource: () => ScheduleSource(
    client: MockClient(
      (_) async => http.Response(
        jsonEncode(data),
        200,
        headers: {
          'content-type': 'application/json; charset=utf-8',
          'x-schedule-checked-at': '2026-10-28T00:00:00Z',
        },
      ),
    ),
  ),
  loadHolidays: () async {},
);
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  for (final scale in [1.0, 2.0]) {
    testWidgets('home search works at 320px with text scale $scale', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: true),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: HomeScreen(repository: repository()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsOneWidget);
      expect(find.text('종점에서 출발하는 시간,'), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.enterText(find.byType(TextField), '없는종점');
      await tester.pumpAndSettle();
      expect(find.textContaining(ko('일치하는 노선이나 종점이 없어요.')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.enterText(find.byType(TextField), '2');
      await tester.pumpAndSettle();
      expect(find.text('2번'), findsOneWidget);
      await tester.tap(find.byTooltip('검색 지우기'));
      await tester.pumpAndSettle();
      // 검색창 포커스가 풀리면 즐겨찾기·목록이 다시 보인다.
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      expect(find.text('노선'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
