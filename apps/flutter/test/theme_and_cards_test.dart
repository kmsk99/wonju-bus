import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wonju_bus_flutter/utils/ko_text.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wonju_bus_flutter/app.dart';
import 'package:wonju_bus_flutter/data/favorites.dart';
import 'package:wonju_bus_flutter/data/holiday_calendar.dart';
import 'package:wonju_bus_flutter/data/schedule_directory.dart';
import 'package:wonju_bus_flutter/features/home/home_screen.dart';
import 'package:wonju_bus_flutter/features/routes/bus_detail_screen.dart';
import 'package:wonju_bus_flutter/models/bus_models.dart';
import 'package:wonju_bus_flutter/theme/app_theme.dart';
import 'package:wonju_bus_flutter/utils/time_format.dart';
import 'package:wonju_bus_flutter/widgets/favorite_cards.dart';
import 'home_layout_test.dart' show repository;

BusData bus(String file, Map<String, dynamic> json) =>
    BusData.fromJson(json)..fileName = file;

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('즐겨찾기 카드는 출발 종점·시각·남은 시간·이어서 오는 시각을 보여 준다', (tester) async {
    HolidayCalendar.instance.years['2026'] = {};
    addTearDown(HolidayCalendar.instance.years.clear);
    final json = {
      'routeInfo': {
        'routeNumber': '2',
        'origin': '관설동종점',
        'destination': '횡성',
        'firstBusTime': '11:00',
        'lastBusTime': '12:00',
        'operationCount': '3',
        'interval': '-',
      },
      'operationInfo': [
        for (final t in ['11:36', '11:50', '12:15'])
          {
            'operationNumber': '1',
            'departureTime': t,
            'arrivalTime': '-',
            'departureName': '관설동종점',
            'arrivalName': '횡성',
            'category': '공통',
            'note': '',
          },
      ],
    };
    final buses = [bus('wonju-bus-2.json', json)];
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        home: Scaffold(
          body: FavoriteCard(
            favorite: const Favorite('route', '2', '관설동종점'),
            buses: buses,
            directory: ScheduleDirectory(buses),
            now: DateTime.parse('2026-11-30T11:10:00+09:00'),
          ),
        ),
      ),
    );
    expect(find.text('2'), findsOneWidget); // 번호 배지
    expect(find.text(ko('관설동종점 출발')), findsOneWidget);
    expect(find.text('11:36'), findsOneWidget);
    expect(find.text('26분 후'), findsOneWidget);
    expect(find.text('이어서 11:50 · 12:15'), findsOneWidget);
  });

  testWidgets('홈에 즐겨찾기가 있으면 검색창 아래 맨 위에 카드가 나온다', (tester) async {
    SharedPreferences.setMockInitialValues({
      'favorites.v2': [
        jsonEncode(['route', '2', '관설동']),
      ],
    });
    final saved = Favorites.instance;
    await saved.load();
    addTearDown(() async {
      for (final f in saved.entries) {
        await saved.toggle(f.kind, f.name);
      }
    });
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        home: HomeScreen(repository: repository()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('즐겨찾기'), findsOneWidget);
    expect(find.text(ko('관설동 출발')), findsOneWidget);
    expect(find.text('06:00'), findsOneWidget);
    // 즐겨찾기가 없을 때의 한 줄 안내는 사라진다.
    expect(find.textContaining('☆를 누르면'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('다크 테마로 홈과 노선 상세가 그려지고 토큰 색이 쓰인다', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        themeMode: ThemeMode.dark,
        home: HomeScreen(repository: repository()),
      ),
    );
    await tester.pumpAndSettle();
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(
      Theme.of(tester.element(find.byType(Scaffold).first)).brightness,
      Brightness.dark,
    );
    expect(
      Theme.of(
        tester.element(find.byType(Scaffold).first),
      ).scaffoldBackgroundColor,
      BusColors.dark.canvas,
    );
    expect(scaffold.appBar, isNotNull);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        themeMode: ThemeMode.dark,
        home: BusDetailScreen(routeNumber: '2', repository: repository()),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('다음 출발'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('다크·라이트 본문 대비가 AA(4.5:1) 이상이다', () {
    double lum(Color c) {
      double ch(double v) =>
          v <= 0.03928 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4).toDouble();
      return 0.2126 * ch(c.r) + 0.7152 * ch(c.g) + 0.0722 * ch(c.b);
    }

    double ratio(Color a, Color b) {
      final x = lum(a), y = lum(b);
      return (x > y ? x + 0.05 : y + 0.05) / (x > y ? y + 0.05 : x + 0.05);
    }

    for (final c in [BusColors.light, BusColors.dark]) {
      for (final bg in [c.canvas, c.card]) {
        expect(ratio(c.ink, bg), greaterThanOrEqualTo(4.5));
        expect(ratio(c.muted, bg), greaterThanOrEqualTo(4.5));
        expect(ratio(c.note, bg), greaterThanOrEqualTo(4.5));
        expect(ratio(c.warning, bg), greaterThanOrEqualTo(4.5));
      }
      expect(ratio(c.onBadge, c.badge), greaterThanOrEqualTo(4.5));
      expect(
        ratio(c.heroForeground, c.heroBackground),
        greaterThanOrEqualTo(4.5),
      );
      expect(ratio(c.heroMuted, c.heroBackground), greaterThanOrEqualTo(4.5));
      expect(ratio(c.heroAccent, c.heroBackground), greaterThanOrEqualTo(4.5));
    }
  });

  testWidgets('앱 정보에 버전과 출처 링크·문의 주소가 보이고 앱은 시스템 테마를 따른다', (tester) async {
    PackageInfo.setMockInitialValues(
      appName: '원주버스',
      packageName: 'com.hellodoing.wonjubus',
      version: '1.1.0',
      buildNumber: '4',
      buildSignature: '',
    );
    await tester.pumpWidget(const WonjuBusApp());
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.system);
    expect(app.darkTheme, isNotNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        home: HomeScreen(repository: repository()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('앱 정보'));
    await tester.pumpAndSettle();
    expect(find.text('버전 1.1.0 (4)'), findsOneWidget);
    expect(
      find.textContaining(
        'http://its.wonju.go.kr/bus/bus04.do',
        findRichText: true,
      ),
      findsOneWidget,
    );
    expect(
      find.textContaining(
        'https://wonjubus.hellodoing.com',
        findRichText: true,
      ),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('320×568에서 노선 상세 첫 화면에 다음 출발 카드가 보인다', (tester) async {
    HolidayCalendar.instance.years['${DateTime.now().year}'] = {};
    addTearDown(HolidayCalendar.instance.years.clear);
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        home: BusDetailScreen(routeNumber: '2', repository: repository()),
      ),
    );
    await tester.pumpAndSettle();
    final card = tester.getRect(find.text('다음 출발'));
    expect(card.bottom, lessThan(568));
    // 실행 요일에 따라 평일·토요일·일요일 시간표가 달라진다.
    expect(find.textContaining('${dayTypeName(DateTime.now())} 시간표'), findsOneWidget);
    expect(find.text(ko('시간표 기준이며 실시간 도착 정보가 아니에요.')), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
