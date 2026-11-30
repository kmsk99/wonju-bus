/// 한글 단어 중간에서 줄이 바뀌지 않도록(word-break: keep-all) 음절 사이에
/// 보이지 않는 WORD JOINER(U+2060)를 넣는다. 공백에서는 그대로 줄바꿈된다.
String ko(String text) {
  final out = StringBuffer();
  int? previous;
  for (final rune in text.runes) {
    final hangul = rune >= 0xAC00 && rune <= 0xD7A3;
    if (hangul &&
        previous != null &&
        previous >= 0xAC00 &&
        previous <= 0xD7A3) {
      out.writeCharCode(0x2060);
    }
    out.writeCharCode(rune);
    previous = rune;
  }
  return out.toString();
}
