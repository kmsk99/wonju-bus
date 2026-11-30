import '../../widgets/ko_text.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import '../../app_routes.dart';
import '../../data/bus_repository.dart';
import '../../data/favorites.dart';
import '../../data/holiday_calendar.dart';
import '../../data/schedule_directory.dart';
import '../../models/bus_models.dart';
import '../../utils/route_timetable.dart';
import '../../widgets/favorite_button.dart';
import '../../theme/app_theme.dart';
import '../../utils/time_format.dart';
import '../../widgets/load_state.dart';
import '../../widgets/route_badge.dart';
import '../../widgets/schedule_status.dart';
import '../routes/bus_detail_screen.dart';

class StopDetailScreen extends StatefulWidget {
  const StopDetailScreen({
    super.key,
    required this.stopName,
    this.repository,
    this.initialDay = 0,
  });
  final String stopName;
  final BusRepository? repository;
  final int initialDay;
  @override
  State<StopDetailScreen> createState() => _StopDetailScreenState();
}

class _StopDetailScreenState extends State<StopDetailScreen>
    with WidgetsBindingObserver {
  late final _repository = widget.repository ?? BusRepository.instance;
  late Future<List<BusData>> _future;
  Timer? _timer;
  int _day = 0;
  bool _remaining = true;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Favorites.instance.load();
    _day = widget.initialDay;
    _future = _repository.loadAllBusData();
    _timer = Timer.periodic(const Duration(minutes: 1), (_) {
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
      return _repository.loadAllBusData();
    }();
    setState(() {
      _future = future;
    });
    try {
      await future;
    } catch (_) {
      /* Visible retry below. */
    }
  }

  void _openRoute(String route) => Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => BusDetailScreen(
        routeNumber: route,
        initialStop: widget.stopName,
        initialDay: _day,
        repository: _repository,
      ),
    ),
  );
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      // 긴 종점 이름은 줄여 보이고 전체 이름은 본문 제목에 있다.
      title: Text(
        widget.stopName,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      actions: [FavoriteButton(kind: 'stop', name: widget.stopName)],
    ),
    body: SafeArea(
      child: FutureBuilder<List<BusData>>(
        future: _future,
        builder: (context, snapshot) {
          if (!snapshot.hasData &&
              snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(semanticsLabel: '종점 시간표 불러오는 중'),
            );
          }
          if (snapshot.hasError) {
            return Center(
              child: LoadState(
                message: '시간표를 불러오지 못했어요. 인터넷 연결을 확인하고 다시 시도하세요.',
                onRetry: () => _reload(force: true),
              ),
            );
          }
          final buses = snapshot.data ?? [];
          final directory = ScheduleDirectory(buses);
          final routes = (directory.terminals[widget.stopName] ?? {}).toList()
            ..sort(compareRoutes);
          if (routes.isEmpty) {
            return const Center(
              child: LoadState(message: '이 종점의 시간표가 없습니다. 뒤로 돌아가 다시 검색해 주세요.'),
            );
          }
          return _content(context, buses, routes);
        },
      ),
    ),
  );

  Widget _content(
    BuildContext context,
    List<BusData> buses,
    List<String> routes,
  ) {
    final colors = context.bus;
    final now = DateTime.now();
    final tomorrow = _day == 1;
    final date = koreaDayStart(now).add(Duration(days: _day));
    final remainingOnly = !tomorrow && _remaining;
    final entries = <({String route, TimetableDeparture departure})>[];
    for (final route in routes) {
      final departures =
          routeTimetable(
                buses.where((bus) => routeKey(bus) == route).toList(),
                date,
              )
              .where(
                (d) =>
                    d.stop == widget.stopName &&
                    (!remainingOnly || !d.at.isBefore(now)),
              )
              .toList();
      if (departures.isNotEmpty) {
        entries.add((route: route, departure: departures.first));
      }
    }
    entries.sort((a, b) => a.departure.at.compareTo(b.departure.at));
    final listed = entries.map((e) => e.route).toSet();
    final others = routes.where((r) => !listed.contains(r)).toList();
    return RefreshIndicator(
      onRefresh: () => _reload(force: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        children: [
          Row(
            children: [
              Icon(
                Icons.place_outlined,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: KoText(
                  '${widget.stopName} 출발',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
            ],
          ),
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
            padding: const EdgeInsets.only(top: 4, bottom: 4),
            child: Text(
              dayLabel(date, dayOffset: _day),
              style: TextStyle(fontSize: 14, color: colors.muted),
            ),
          ),
          if (!tomorrow)
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('남은 출발만 보기'),
              value: _remaining,
              onChanged: (value) => setState(() => _remaining = value),
            ),
          const SizedBox(height: 8),
          if (entries.isEmpty) ...[
            const LoadState(
              message: '표시할 출발 시간이 없습니다.\n날짜를 바꾸거나 전체 시간을 확인하세요.',
            ),
            if (remainingOnly)
              OutlinedButton(
                onPressed: () => setState(() => _remaining = false),
                child: const Text('전체 시간 보기'),
              ),
          ],
          for (final entry in entries)
            _StopRow(
              route: entry.route,
              departure: entry.departure,
              now: now,
              tomorrow: tomorrow,
              onTap: () => _openRoute(entry.route),
            ),
          if (others.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              tomorrow ? '내일 출발이 없는 노선' : '이 조건에 출발이 없는 노선',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final route in others)
                  OutlinedButton(
                    onPressed: () => _openRoute(route),
                    child: Text('$route번 시간표'),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          KoText(
            '시간표 기준이며 실시간 도착 정보가 아니에요. 방학·통학 운행은 노선별 비고와 원주시 공지를 확인하세요.',
            style: TextStyle(fontSize: 14, color: colors.muted),
          ),
          const SizedBox(height: 8),
          ScheduleStatus(
            result: _repository.lastResult,
            onRefresh: () => _reload(force: true),
          ),
          TextButton(
            onPressed: () => Navigator.pushNamedAndRemoveUntil(
              context,
              AppRoutes.home,
              (_) => false,
            ),
            child: const Text('홈으로 이동'),
          ),
        ],
      ),
    );
  }
}

/// 종점 상세의 한 줄: 노선 배지가 맨 앞, 그다음 시각과 남은 시간.
class _StopRow extends StatelessWidget {
  const _StopRow({
    required this.route,
    required this.departure,
    required this.now,
    required this.tomorrow,
    required this.onTap,
  });
  final String route;
  final TimetableDeparture departure;
  final DateTime now;
  final bool tomorrow;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.bus;
    final past = !tomorrow && departure.at.isBefore(now);
    final relative = tomorrow
        ? null
        : past
        ? '출발 시각 지남'
        : relativeDeparture(departure.at, now);
    final dest = departure.destination.trim();
    final hasDest = dest.isNotEmpty && dest != '-' && dest != departure.stop;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        child: Semantics(
          button: true,
          excludeSemantics: true,
          label:
              '$route번, ${spokenTime(departure.time)}${hasDest ? ' $dest 방면' : ''} 출발${relative == null ? '' : ', $relative'}${departure.note.isEmpty ? '' : ', 비고 ${departure.note}'}',
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 72),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: badgeAndBody(
                        context,
                        RouteBadge(route, large: true),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 10,
                              children: [
                                Text(
                                  departure.time,
                                  softWrap: false,
                                  textScaler: capped(context),
                                  style: TextStyle(
                                    fontSize: 26,
                                    fontWeight: FontWeight.w800,
                                    color: colors.ink,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                                if (relative != null)
                                  Text(
                                    relative,
                                    softWrap: false,
                                    textScaler: capped(context),
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: past
                                          ? colors.muted
                                          : Theme.of(
                                              context,
                                            ).colorScheme.primary,
                                    ),
                                  ),
                              ],
                            ),
                            if (hasDest)
                              KoText(
                                '$dest 방면',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: colors.muted,
                                ),
                              ),
                            if (departure.note.isNotEmpty)
                              KoText(
                                departure.note,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14,
                                  color: colors.note,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, color: colors.muted),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
