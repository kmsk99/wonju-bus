/// 웹과 같은 규칙의 검색 정규화·매칭. 규칙은 /tmp 명세 A 참고.
library;

const _hyphens = '‐-‒–—―－';

/// 사용자가 입력한 표현을 데이터에 실제 존재하는 종점 이름으로 바꾸는 별칭.
/// 데이터 확인 결과 '터미널' 외에는 종점명이 없어 다른 별칭은 넣지 않는다.
const Map<String, String> terminalAliases = {
  '버스터미널': '터미널',
  '시외버스터미널': '터미널',
  '고속버스터미널': '터미널',
};

/// 공백 제거, 소문자, 전각 숫자·하이픈 정리, '버스'와 숫자·하이픈 뒤의 '번' 제거.
String normalizeQuery(String input, {bool aliases = true}) {
  final buffer = StringBuffer();
  for (final rune in input.runes) {
    if (rune >= 0xFF10 && rune <= 0xFF19) {
      buffer.writeCharCode(rune - 0xFF10 + 0x30);
    } else if (rune >= 0xFF21 && rune <= 0xFF3A) {
      buffer.writeCharCode(rune - 0xFF21 + 0x41);
    } else if (rune >= 0xFF41 && rune <= 0xFF5A) {
      buffer.writeCharCode(rune - 0xFF41 + 0x61);
    } else {
      final char = String.fromCharCode(rune);
      buffer.write(_hyphens.contains(char) ? '-' : char);
    }
  }
  var text = buffer.toString().replaceAll(RegExp(r'\s+'), '').toLowerCase();
  if (aliases && terminalAliases.containsKey(text)) {
    text = terminalAliases[text]!;
  }
  return text.replaceAll('버스', '').replaceAll(RegExp(r'(?<=[0-9-])번'), '');
}

final _suffix = RegExp(r'(공영정류장|정류장|종점)$');

/// 종점 이름 끝의 '종점'·'정류장'·'공영정류장'을 뗀 이름.
String stripStopSuffix(String normalized) {
  final stripped = normalized.replaceFirst(_suffix, '');
  return stripped.isEmpty ? normalized : stripped;
}

const _choseong = [
  'ㄱ', 'ㄲ', 'ㄴ', 'ㄷ', 'ㄸ', 'ㄹ', 'ㅁ', 'ㅂ', 'ㅃ', 'ㅅ', //
  'ㅆ', 'ㅇ', 'ㅈ', 'ㅉ', 'ㅊ', 'ㅋ', 'ㅌ', 'ㅍ', 'ㅎ',
];

/// 한글 음절은 초성으로, 나머지는 그대로 바꾼다.
String choseongOf(String text) {
  final buffer = StringBuffer();
  for (final rune in text.runes) {
    if (rune >= 0xAC00 && rune <= 0xD7A3) {
      buffer.write(_choseong[(rune - 0xAC00) ~/ 588]);
    } else {
      buffer.writeCharCode(rune);
    }
  }
  return buffer.toString();
}

/// ㄱ-ㅎ 자음만으로 이루어진 입력인지.
bool isChoseongQuery(String normalized) =>
    normalized.isNotEmpty && RegExp(r'^[ㄱ-ㅎ]+$').hasMatch(normalized);

/// 숫자·하이픈만 있으면 노선 번호로 본다.
bool isRouteNumberQuery(String normalized) =>
    RegExp(r'^[0-9][0-9-]*$').hasMatch(normalized);

/// 0 정확, 1 접두, 2 포함, null 불일치.
int? matchTier(String query, String target) {
  if (query.isEmpty || target.isEmpty) return null;
  if (target == query) return 0;
  if (target.startsWith(query)) return 1;
  if (target.contains(query)) return 2;
  return null;
}

int? _best(int? a, int? b) => a == null ? b : (b == null ? a : (a < b ? a : b));

/// 종점 이름과 질의의 일치 단계(초성·접미사 없는 이름 포함).
int? terminalTier(String rawQuery, String name) {
  final query = normalizeQuery(rawQuery);
  if (query.isEmpty) return null;
  final target = normalizeQuery(name, aliases: false);
  if (isChoseongQuery(query)) {
    return matchTier(query, choseongOf(target)) ??
        matchTier(query, choseongOf(stripStopSuffix(target)));
  }
  var tier = _best(
    matchTier(query, target),
    matchTier(stripStopSuffix(query), stripStopSuffix(target)),
  );
  tier = _best(tier, matchTier(query, stripStopSuffix(target)));
  return tier;
}

/// 노선 번호 또는 기점·종점 이름과 질의의 일치 단계.
int? routeTier(String rawQuery, String routeNumber, List<String> names) {
  final query = normalizeQuery(rawQuery);
  if (query.isEmpty) return null;
  final number = normalizeQuery(routeNumber, aliases: false);
  if (isRouteNumberQuery(query)) return matchTier(query, number);
  var tier = matchTier(query, number);
  for (final name in names) {
    tier = _best(tier, terminalTier(rawQuery, name));
  }
  return tier;
}

int editDistance(String a, String b) {
  if (a == b) return 0;
  if (a.isEmpty) return b.length;
  if (b.isEmpty) return a.length;
  var previous = List<int>.generate(b.length + 1, (i) => i);
  for (var i = 1; i <= a.length; i++) {
    final current = List<int>.filled(b.length + 1, 0)..[0] = i;
    for (var j = 1; j <= b.length; j++) {
      final cost = a[i - 1] == b[j - 1] ? 0 : 1;
      current[j] = [
        previous[j] + 1,
        current[j - 1] + 1,
        previous[j - 1] + cost,
      ].reduce((x, y) => x < y ? x : y);
    }
    previous = current;
  }
  return previous.last;
}

/// 0~1. 질의와 이름이 얼마나 비슷한지(편집 거리 + 글자 겹침).
double similarity(String rawQuery, String rawTarget) {
  final query = normalizeQuery(rawQuery);
  final target = stripStopSuffix(normalizeQuery(rawTarget, aliases: false));
  if (query.isEmpty || target.isEmpty) return 0;
  final distance = editDistance(query, target);
  final byDistance =
      1 -
      distance / (query.length > target.length ? query.length : target.length);
  final shared = query.split('').toSet().intersection(target.split('').toSet());
  final byChars = shared.length / query.split('').toSet().length;
  // 한 글자만 겹친 경우는 후보로 삼지 않는다.
  final overlap = shared.length >= 2 || query.length == 1 ? byChars * 0.8 : 0.0;
  return byDistance > overlap ? byDistance : overlap;
}

/// 가까운 후보(점수 내림차순, 최대 [limit]개).
List<String> closestMatches(
  String query,
  Iterable<String> names, {
  int limit = 5,
  double threshold = 0.4,
}) {
  final scored =
      <(String, double)>[
          for (final name in names) (name, similarity(query, name)),
        ].where((entry) => entry.$2 >= threshold).toList()
        ..sort((a, b) => b.$2.compareTo(a.$2));
  return scored.take(limit).map((entry) => entry.$1).toList();
}
