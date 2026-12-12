import 'package:flutter_test/flutter_test.dart';
import 'package:wonju_bus_flutter/utils/ko_text.dart';

void main() {
  test('연속된 완성형 한글 음절 사이에만 WORD JOINER를 넣는다', () {
    expect(ko('원주버스 2번'), '원\u2060주\u2060버\u2060스 2번');
    expect(ko('가힣'), '가\u2060힣');
    expect(ko(''), '');
    expect(ko('가'), '가');
  });

  test('초성·기호·개행·이모지를 보존하고 이미 처리한 문구에 중복 삽입하지 않는다', () {
    const raw = 'ㄱㅅㄷ 원주🚍횡성\nA-2·첫차';
    const expected = 'ㄱㅅㄷ 원\u2060주🚍횡\u2060성\nA-2·첫\u2060차';
    expect(ko(raw), expected);
    expect(ko(expected), expected);
  });
}
