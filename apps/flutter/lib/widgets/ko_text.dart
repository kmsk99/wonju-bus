import 'package:flutter/material.dart';
import '../utils/ko_text.dart';

/// 한글 단어 중간에서 줄이 바뀌지 않게(keep-all) 표시하되, 스크린 리더에는
/// 보이지 않는 WORD JOINER가 섞이지 않은 원문을 읽어 준다.
class KoText extends StatelessWidget {
  const KoText(
    this.text, {
    super.key,
    this.style,
    this.textAlign,
    this.textScaler,
    this.maxLines,
    this.overflow,
    this.softWrap,
  });
  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;
  final TextScaler? textScaler;
  final int? maxLines;
  final TextOverflow? overflow;
  final bool? softWrap;

  @override
  Widget build(BuildContext context) => Text(
    ko(text),
    semanticsLabel: text,
    style: style,
    textAlign: textAlign,
    textScaler: textScaler,
    maxLines: maxLines,
    overflow: overflow,
    softWrap: softWrap,
  );
}
