import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wonju_bus_flutter/utils/ko_text.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wonju_bus_flutter/features/routes/bus_detail_screen.dart';
import 'package:wonju_bus_flutter/features/stops/stop_detail_screen.dart';
import 'package:wonju_bus_flutter/widgets/favorite_button.dart';
import 'home_layout_test.dart' show repository;

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  for (final scale in [1.0, 2.0]) {
    for (final stop in [false, true]) {
      testWidgets(
        '${stop ? "terminal" : "route"} detail at 320px scale $scale',
        (tester) async {
          tester.view.physicalSize = const Size(320, 900);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          await tester.pumpWidget(
            MaterialApp(
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(scale)),
                child: child!,
              ),
              home: stop
                  ? StopDetailScreen(stopName: '관설동', repository: repository())
                  : BusDetailScreen(routeNumber: '2', repository: repository()),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.byType(FavoriteButton), findsOneWidget);
          if (!stop) {
            await tester.scrollUntilVisible(find.text('남은 출발만 보기'), 200);
            expect(find.byType(SwitchListTile), findsOneWidget);
            await tester.drag(find.byType(ListView), const Offset(0, 2000));
            await tester.pumpAndSettle();
            await tester.tap(find.text('내일'));
            await tester.pumpAndSettle();
            // 내일에는 "남은 출발만 보기"가 없다.
            expect(find.byType(SwitchListTile), findsNothing);
            await tester.tap(find.text(ko('장양리 출발')));
            await tester.pumpAndSettle();
            await tester.scrollUntilVisible(find.text('07:00').first, 160);
            expect(find.text('07:00'), findsWidgets);
            expect(tester.takeException(), isNull);
          }
          await tester.pumpWidget(const SizedBox.shrink());
        },
      );
    }
  }
}
