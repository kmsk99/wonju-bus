import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wonju_bus_flutter/utils/ko_text.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wonju_bus_flutter/features/routes/bus_list_screen.dart';
import 'package:wonju_bus_flutter/features/stops/stops_screen.dart';
import 'package:wonju_bus_flutter/features/stops/stop_detail_screen.dart';
import 'package:wonju_bus_flutter/features/routes/bus_detail_screen.dart';
import 'package:wonju_bus_flutter/widgets/route_badge.dart';
import 'home_layout_test.dart' show repository;

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  for (final stops in [false, true]) {
    testWidgets(
      'directory remains searchable with 200% text and keyboard: $stops',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(2),
                viewInsets: const EdgeInsets.only(bottom: 280),
              ),
              child: child!,
            ),
            home: stops
                ? StopsScreen(repository: repository())
                : BusListScreen(repository: repository()),
          ),
        );
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), '없는종점');
        await tester.pumpAndSettle();
        await tester.drag(find.byType(ListView), const Offset(0, -600));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('검색 초기화'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('검색 초기화'));
        await tester.pumpAndSettle();
        expect(find.text('검색 결과 ${stops ? 2 : 1}개'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }
  testWidgets('terminal opens route with selected day and departure place', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: StopDetailScreen(
          stopName: '장양리',
          initialDay: 1,
          repository: repository(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(RouteBadge));
    await tester.pumpAndSettle();
    final detail = tester.widget<BusDetailScreen>(find.byType(BusDetailScreen));
    expect(detail.initialDay, 1);
    expect(detail.initialStop, '장양리');
    expect(
      tester
          .widget<ChoiceChip>(
            find.ancestor(
              of: find.text(ko('장양리 출발')),
              matching: find.byType(ChoiceChip),
            ),
          )
          .selected,
      isTrue,
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
