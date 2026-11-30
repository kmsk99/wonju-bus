import 'ko_text.dart';
import 'package:flutter/material.dart';
import '../data/schedule_source.dart';
import '../theme/app_theme.dart';
import '../utils/time_format.dart';

/// 데이터 상태 한 줄(아이콘 + 확인일)과 새로고침 아이콘 버튼.
class ScheduleStatus extends StatelessWidget {
  const ScheduleStatus({
    super.key,
    required this.result,
    required this.onRefresh,
    this.now,
  });
  final ScheduleResult? result;
  final VoidCallback onRefresh;
  final DateTime? now;

  static String message(ScheduleResult? result, DateTime now) {
    final checked = result?.checkedAt;
    final date = checked == null ? null : monthDay(checked);
    if (isScheduleStale(checked, now)) {
      return '시간표 확인이 늦어지고 있어요(마지막 확인 $date)';
    }
    final online = result?.origin == ScheduleOrigin.online;
    final base = online ? '시간표 확인' : '저장된 시간표 · 온라인 갱신 실패 · 확인';
    return date == null
        ? (online ? '시간표 확인일 알 수 없음' : '저장된 시간표 · 온라인 갱신 실패')
        : '$base $date';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.bus;
    final at = now ?? DateTime.now();
    final stale = isScheduleStale(result?.checkedAt, at);
    final online = result?.origin == ScheduleOrigin.online;
    final color = stale ? colors.warning : colors.muted;
    return Row(
      children: [
        Icon(
          stale
              ? Icons.warning_amber_rounded
              : online
              ? Icons.cloud_done_outlined
              : Icons.offline_pin_outlined,
          size: 20,
          color: color,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: KoText(
            message(result, at),
            style: TextStyle(
              fontSize: 14,
              color: color,
              fontWeight: stale ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
        ),
        IconButton(
          tooltip: '시간표 새로고침',
          onPressed: onRefresh,
          icon: const Icon(Icons.refresh_rounded),
        ),
      ],
    );
  }
}
