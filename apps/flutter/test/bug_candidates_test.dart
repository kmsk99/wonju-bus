import 'package:flutter_test/flutter_test.dart';
import 'package:wonju_bus_flutter/utils/search.dart';
import 'package:wonju_bus_flutter/utils/time_format.dart';

void main() {
  test('확인 후 정확히 10일에는 경고하지 않고 10일 1시간에는 경고한다', () {
    final checked = DateTime.utc(2026, 11, 20);
    expect(isScheduleStale(checked, DateTime.utc(2026, 11, 30)), isFalse);
    expect(isScheduleStale(checked, DateTime.utc(2026, 11, 30, 1)), isTrue);
  });

  test('노선 번호 뒤의 번만 제거하고 번개시장은 보존한다', () {
    expect(normalizeQuery('2번'), '2');
    expect(normalizeQuery('번개시장'), '번개시장');
  });
}
