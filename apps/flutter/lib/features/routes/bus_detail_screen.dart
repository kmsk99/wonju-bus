import '../../widgets/ko_text.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import '../stops/stop_detail_screen.dart';
import '../../data/bus_repository.dart';
import '../../data/favorites.dart';
import '../../data/holiday_calendar.dart';
import '../../data/schedule_directory.dart';
import '../../models/bus_models.dart';
import '../../theme/app_theme.dart';
import '../../utils/route_timetable.dart';
import '../../utils/time_format.dart';
import '../../widgets/favorite_button.dart';
import '../../widgets/load_state.dart';
import '../../widgets/route_badge.dart';
import '../../widgets/schedule_status.dart';

class BusDetailScreen extends StatefulWidget {
  const BusDetailScreen({
    super.key,
    required this.routeNumber,
    this.repository,
    this.initialStop,
    this.initialDay = 0,
  });
  final String routeNumber;
  final BusRepository? repository;
  final String? initialStop;
  final int initialDay;
  @override
  State<BusDetailScreen> createState() => _BusDetailScreenState();
}

class _BusDetailScreenState extends State<BusDetailScreen>
    with WidgetsBindingObserver {
  late final _repository = widget.repository ?? BusRepository.instance;
  late Future<List<BusData>> _future;
  Timer? _timer;
  String? _stop;
  int _day = 0;
  bool _remaining = true;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Favorites.instance.load();
    _stop = widget.initialStop;
    _day = widget.initialDay;
    _future = _repository.loadRouteVariants(widget.routeNumber);
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _reload();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _reload({bool force = false}) async {
    final future = () async {
      if (force) await _repository.refresh();
      return _repository.loadRouteVariants(widget.routeNumber);
    }();
    setState(() {
      _future = future;
    });
    try {
      await future;
    } catch (_) {
      /* Retry is visible below. */
    }
  }

  void _selectStop(String stop) {
    setState(() => _stop = stop);
    // 즐겨찾기한 노선이면 마지막으로 본 출발 종점을 기억해 홈에서 바로 보여 준다.
    Favorites.instance.rememberStop(widget.routeNumber, stop);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text('${widget.routeNumber}번'),
      actions: [
        FavoriteButton(kind: 'route', name: widget.routeNumber, stop: _stop),
      ],
    ),
    body: SafeArea(
      child: FutureBuilder<List<BusData>>(
        future: _future,
        builder: (context, snapshot) {
          if (!snapshot.hasData &&
              snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(semanticsLabel: '노선 시간표 불러오는 중'),
            );
          }
          if (snapshot.hasError) {
            return Center(
              child: LoadState(
                message: '시간표를 불러오지 못했어요.',
                onRetry: () => _reload(force: true),
              ),
            );
          }
          final buses = snapshot.data ?? [];
          if (buses.isEmpty) {
            return const Center(
              child: LoadState(message: '이 노선의 시간표가 없습니다. 뒤로 돌아가 다시 검색해 주세요.'),
            );
          }
          return _content(context, buses);
        },
      ),
    ),
  );

  Widget _content(BuildContext context, List<BusData> buses) {
    final colors = context.bus;
    final now = DateTime.now();
    final date = koreaDayStart(now).add(Duration(days: _day));
    final all = routeTimetable(buses, date);
    final directory = ScheduleDirectory(buses);
    final stops = directory.terminals.keys.toList();
    final active = stops.contains(_stop)
        ? _stop!
        : (stops.isEmpty ? null : stops.first);
    final direction = all.where((entry) => entry.stop == active).toList();
    final upcoming = direction
        .where((entry) => !entry.at.isBefore(now))
        .toList();
    final tomorrow = _day == 1;
    final visible = !tomorrow && _remaining ? upcoming : direction;
    final next = upcoming.isEmpty ? null : upcoming.first;
    final later = upcoming.skip(1).take(2).toList();
    final ends = routeEndsLabel(
      directory.routes[widget.routeNumber] ?? buses.first.routeInfo,
    );
    final hasNote = visible.any((entry) => entry.note.isNotEmpty);
    return RefreshIndicator(
      onRefresh: () => _reload(force: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        children: [
          badgeAndBody(
            context,
            ExcludeSemantics(
              child: RouteBadge(widget.routeNumber, large: true),
            ),
            KoText(
              ends.isEmpty ? '${widget.routeNumber}번 시간표' : ends,
              textScaler: capped(context, 1.8),
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          if (stops.length > 1) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final stop in stops)
                  ChoiceChip(
                    label: KoText('$stop 출발'),
                    selected: active == stop,
                    onSelected: (_) => _selectStop(stop),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final day in [0, 1])
                ChoiceChip(
                  label: Text(day == 0 ? '오늘' : '내일'),
                  selected: _day == day,
                  onSelected: (_) => setState(() => _day = day),
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 12),
            child: Text(
              dayLabel(date, dayOffset: _day),
              style: TextStyle(fontSize: 14, color: colors.muted),
            ),
          ),
          _NextCard(
            next: next,
            later: later,
            now: now,
            tomorrow: tomorrow,
            onShowTomorrow: () => setState(() => _day = 1),
          ),
          const SizedBox(height: 12),
          ScheduleStatus(
            result: _repository.lastResult,
            onRefresh: () => _reload(force: true),
          ),
          if (!tomorrow)
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('남은 출발만 보기'),
              subtitle: Text('${visible.length}회'),
              value: _remaining,
              onChanged: (value) => setState(() => _remaining = value),
            )
          else
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                '내일 ${visible.length}회',
                style: TextStyle(color: colors.muted),
              ),
            ),
          if (hasNote)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: KoText(
                '비고가 있는 출발은 시간 옆 안내를 확인하세요. 방학·통학 운행은 원주시 공지도 확인하세요.',
                style: TextStyle(fontSize: 14, color: colors.note),
              ),
            ),
          if (visible.isEmpty) ...[
            const LoadState(message: '표시할 출발 시간이 없습니다.\n날짜나 출발 종점을 바꿔보세요.'),
            if (!tomorrow && _remaining)
              OutlinedButton(
                onPressed: () => setState(() => _remaining = false),
                child: const Text('전체 시간 보기'),
              ),
          ],
          ..._groups(visible, now, tomorrow),
          if (active != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: OutlinedButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => StopDetailScreen(
                      stopName: active,
                      initialDay: _day,
                      repository: _repository,
                    ),
                  ),
                ),
                icon: const Icon(Icons.place_outlined),
                label: KoText('$active의 다른 노선 보기'),
              ),
            ),
        ],
      ),
    );
  }

  /// 시(hour)별로 묶어 한 카드에 보여 준다.
  List<Widget> _groups(
    List<TimetableDeparture> visible,
    DateTime now,
    bool tomorrow,
  ) {
    final byHour = <int, List<TimetableDeparture>>{};
    for (final entry in visible) {
      byHour
          .putIfAbsent(int.tryParse(entry.time.split(':').first) ?? 0, () => [])
          .add(entry);
    }
    return [
      for (final hour in byHour.keys)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                  child: Text(
                    '$hour시',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: context.bus.muted,
                    ),
                  ),
                ),
                for (final entry in byHour[hour]!)
                  _TimetableRow(entry: entry, now: now, tomorrow: tomorrow),
                const SizedBox(height: 4),
              ],
            ),
          ),
        ),
    ];
  }
}

class _NextCard extends StatelessWidget {
  const _NextCard({
    required this.next,
    required this.later,
    required this.now,
    required this.tomorrow,
    required this.onShowTomorrow,
  });
  final TimetableDeparture? next;
  final List<TimetableDeparture> later;
  final DateTime now;
  final bool tomorrow;
  final VoidCallback onShowTomorrow;

  @override
  Widget build(BuildContext context) {
    final colors = context.bus;
    final next = this.next;
    final relative = next == null || tomorrow
        ? null
        : relativeDeparture(next.at, now);
    final label = tomorrow ? '내일 첫 출발' : '다음 출발';
    final tabular = const [FontFeature.tabularFigures()];
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.heroBackground,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 16, color: colors.heroMuted)),
          const SizedBox(height: 4),
          if (next == null) ...[
            KoText(
              tomorrow ? '내일은 운행 시간표가 없어요' : '오늘 남은 출발이 없어요',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: colors.heroForeground,
              ),
            ),
            if (!tomorrow) ...[
              const SizedBox(height: 12),
              FilledButton.tonal(
                onPressed: onShowTomorrow,
                child: const Text('내일 시간표 보기'),
              ),
            ],
          ] else ...[
            Semantics(
              label:
                  '$label ${spokenTime(next.time)} ${next.stop}에서 ${next.destination} 방면${relative == null ? '' : ', $relative'}',
              excludeSemantics: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.end,
                    spacing: 12,
                    children: [
                      Text(
                        next.time,
                        softWrap: false,
                        textScaler: capped(context),
                        style: TextStyle(
                          color: colors.heroForeground,
                          fontSize: 44,
                          height: 1.15,
                          fontWeight: FontWeight.w800,
                          fontFeatures: tabular,
                        ),
                      ),
                      if (relative != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Text(
                            relative,
                            softWrap: false,
                            textScaler: capped(context),
                            style: TextStyle(
                              color: colors.heroAccent,
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                    ],
                  ),
                  KoText(
                    '${next.stop} → ${next.destination}',
                    style: TextStyle(
                      color: colors.heroForeground,
                      fontSize: 16,
                    ),
                  ),
                  if (later.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: '이후  ',
                            style: TextStyle(color: colors.heroMuted),
                          ),
                          TextSpan(
                            text: later.map((e) => e.time).join('  ·  '),
                            style: TextStyle(
                              color: colors.heroForeground,
                              fontWeight: FontWeight.w700,
                              fontFeatures: tabular,
                            ),
                          ),
                        ],
                      ),
                      style: const TextStyle(fontSize: 18),
                    ),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          KoText(
            '시간표 기준이며 실시간 도착 정보가 아니에요.',
            style: TextStyle(fontSize: 14, color: colors.heroMuted),
          ),
        ],
      ),
    );
  }
}

class _TimetableRow extends StatelessWidget {
  const _TimetableRow({
    required this.entry,
    required this.now,
    required this.tomorrow,
  });
  final TimetableDeparture entry;
  final DateTime now;
  final bool tomorrow;

  @override
  Widget build(BuildContext context) {
    final colors = context.bus;
    final past = !tomorrow && entry.at.isBefore(now);
    final relative = past || tomorrow ? null : shortRelative(entry.at, now);
    final semantics = departureSemantics(
      time: entry.time,
      stop: entry.stop,
      relative: past || tomorrow ? null : relativeDeparture(entry.at, now),
      past: past,
    );
    return Semantics(
      label: entry.note.isEmpty ? semantics : '$semantics, 비고 ${entry.note}',
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                entry.time,
                softWrap: false,
                textScaler: capped(context),
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  color: past ? colors.muted : colors.ink,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (relative != null)
                      Text(
                        relative,
                        softWrap: false,
                        textScaler: capped(context),
                        style: TextStyle(
                          fontSize: 16,
                          color: colors.muted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    if (past)
                      Text(
                        '지남',
                        style: TextStyle(fontSize: 14, color: colors.muted),
                      ),
                    if (entry.note.isNotEmpty)
                      KoText(
                        entry.note,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 14, color: colors.note),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
