import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wonju_bus_flutter/data/schedule_source.dart';
import 'package:wonju_bus_flutter/theme/app_theme.dart';
import 'package:wonju_bus_flutter/widgets/schedule_status.dart';

ScheduleResult result(ScheduleOrigin origin, String checked) =>
    ScheduleResult({}, origin, DateTime.parse(checked));

void main() {
  final now = DateTime.parse('2026-11-30T03:00:00Z');
  test('확인한 지 10일이 넘으면 문구로 경고한다', () {
    expect(
      ScheduleStatus.message(
        result(ScheduleOrigin.online, '2026-11-16T02:00:00Z'),
        now,
      ),
      '시간표 확인이 늦어지고 있어요(마지막 확인 11/16)',
    );
  });
  test('최근이면 확인일만, 오프라인이면 갱신 실패를 알린다', () {
    expect(
      ScheduleStatus.message(
        result(ScheduleOrigin.online, '2026-11-28T02:00:00Z'),
        now,
      ),
      '시간표 확인 11/28',
    );
    expect(
      ScheduleStatus.message(
        result(ScheduleOrigin.cache, '2026-11-28T02:00:00Z'),
        now,
      ),
      '저장된 시간표 · 온라인 갱신 실패 · 확인 11/28',
    );
  });
  testWidgets('새로고침은 라벨이 있는 48dp 아이콘 버튼이다', (tester) async {
    var tapped = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        home: Scaffold(
          body: ScheduleStatus(
            result: result(ScheduleOrigin.online, '2026-11-28T02:00:00Z'),
            onRefresh: () => tapped++,
            now: now,
          ),
        ),
      ),
    );
    final button = find.byTooltip('시간표 새로고침');
    expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
    expect(tester.getSize(button).width, greaterThanOrEqualTo(48));
    await tester.tap(button);
    expect(tapped, 1);
  });
}
