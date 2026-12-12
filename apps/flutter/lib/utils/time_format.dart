import '../data/holiday_calendar.dart';
import 'day_type_utils.dart';

/// "오후 9:20" 형식(한국 시간).
String clockLabel(DateTime at) {
  final kst = koreaTime(at);
  final hour = kst.hour;
  final h12 = hour % 12 == 0 ? 12 : hour % 12;
  final minute = kst.minute.toString().padLeft(2, '0');
  return '${hour < 12 ? '오전' : '오후'} $h12:$minute';
}

/// 남은 시간 표기. <1분 "곧 출발", <60분 "N분 후", <180분 "H시간 M분 후",
/// 그 이상은 상대 시간 대신 "오후 9:20 출발"(다른 날이면 "내일 "을 붙인다).
String relativeDeparture(DateTime at, DateTime now) {
  final seconds = at.difference(now).inSeconds;
  if (seconds < 60) return '곧 출발';
  final minutes = seconds ~/ 60;
  if (minutes < 60) return '$minutes분 후';
  if (minutes < 180) {
    final h = minutes ~/ 60, m = minutes % 60;
    return m == 0 ? '$h시간 후' : '$h시간 $m분 후';
  }
  final tomorrow = koreaDate(at) != koreaDate(now);
  return '${tomorrow ? '내일 ' : ''}${clockLabel(at)} 출발';
}

/// 3시간 미만일 때만 상대 시간을 돌려주고, 그 이상이면 null.
String? shortRelative(DateTime at, DateTime now) {
  final seconds = at.difference(now).inSeconds;
  return seconds < 180 * 60 ? relativeDeparture(at, now) : null;
}

const _weekdays = ['월', '화', '수', '목', '금', '토', '일'];

/// 운행 구분: 평일 / 토요일 / 일요일·공휴일. 공휴일 정보를 모르면 null.
String? dayTypeName(DateTime date) {
  final types = getCurrentDayTypes(now: date);
  if (types.first == '공통') return null;
  return switch (types.first) {
    '평일' => '평일',
    '토요일' => '토요일',
    _ => '일요일·공휴일',
  };
}

/// "오늘 · 11월 30일 (월) · 평일 시간표"
String dayLabel(DateTime date, {required int dayOffset}) {
  final kst = koreaTime(date);
  final type = dayTypeName(date);
  final parts = [
    dayOffset == 0 ? '오늘' : '내일',
    '${kst.month}월 ${kst.day}일 (${_weekdays[kst.weekday - 1]})',
    if (type != null) '$type 시간표',
  ];
  return parts.join(' · ');
}

/// "시간표 확인이 늦어지고 있어요" 경고 기준(일).
const staleScheduleDays = 10;

bool isScheduleStale(DateTime? checkedAt, DateTime now) =>
    checkedAt != null &&
    now.difference(checkedAt) > const Duration(days: staleScheduleDays);

String monthDay(DateTime at) {
  final kst = koreaTime(at);
  return '${kst.month}/${kst.day}';
}

/// "11:36" → "11시 36분"(정각이면 "11시 정각").
String spokenTime(String time) {
  final parts = time.split(':');
  if (parts.length != 2) return time;
  final h = int.tryParse(parts[0]), m = int.tryParse(parts[1]);
  if (h == null || m == null) return time;
  return m == 0 ? '$h시 정각' : '$h시 $m분';
}

/// "11시 36분 관설동종점 출발, 26분 후"
String departureSemantics({
  required String time,
  required String stop,
  String? relative,
  bool past = false,
}) {
  final tail = past ? '출발 시각 지남' : relative;
  return '${spokenTime(time)} $stop 출발${tail == null ? '' : ', $tail'}';
}
