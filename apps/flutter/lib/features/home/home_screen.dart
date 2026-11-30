import '../../widgets/ko_text.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import '../../app_routes.dart';
import '../../data/bus_repository.dart';
import '../../data/favorites.dart';
import '../../data/schedule_directory.dart';
import '../../models/bus_models.dart';
import '../../theme/app_theme.dart';
import '../../utils/search.dart';
import '../../widgets/about_dialog.dart';
import '../../widgets/directory_tiles.dart';
import '../../widgets/favorite_cards.dart';
import '../../widgets/load_state.dart';
import '../../widgets/route_badge.dart';
import '../../widgets/schedule_status.dart';

class _HomeData {
  const _HomeData(this.buses, this.directory);
  final List<BusData> buses;
  final ScheduleDirectory directory;
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.repository});
  final BusRepository? repository;
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final BusRepository _repository =
      widget.repository ?? BusRepository.instance;
  final _search = TextEditingController();
  final _focus = FocusNode();
  late Future<_HomeData> _future;
  Timer? _timer;
  String _query = '';
  @override
  void initState() {
    super.initState();
    Favorites.instance.load();
    _future = _load();
    _search.addListener(() {
      if (_search.text.trim() != _query) {
        setState(() => _query = _search.text.trim());
      }
    });
    // 남은 시간("곧 출발")을 최신으로 유지한다.
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  Future<_HomeData> _load() async {
    final buses = await _repository.loadAllBusData();
    return _HomeData(buses, ScheduleDirectory(buses));
  }

  Future<void> _refresh() async {
    final future = () async {
      await _repository.refresh();
      return _load();
    }();
    setState(() {
      _future = future;
    });
    try {
      await future;
    } catch (_) {
      /* FutureBuilder offers retry. */
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _search.dispose();
    _focus.dispose();
    super.dispose();
  }

  /// 검색어가 있을 때만 즐겨찾기·목록을 접는다(포커스만으로는 접지 않는다).
  bool get _searching => _query.isNotEmpty;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('원주버스'),
      actions: [
        IconButton(
          tooltip: '앱 정보',
          icon: const Icon(Icons.info_outline_rounded),
          onPressed: () => showAppInfo(context),
        ),
      ],
    ),
    body: SafeArea(
      child: RefreshIndicator(
        onRefresh: _refresh,
        child: CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                    child: Semantics(
                      label: '버스 번호 또는 종점 검색',
                      child: cappedField(
                        context,
                        TextField(
                          controller: _search,
                          focusNode: _focus,
                          textInputAction: TextInputAction.search,
                          onTapOutside: (_) => _focus.unfocus(),
                          style: const TextStyle(fontSize: 18),
                          decoration: InputDecoration(
                            hintText: '버스 번호나 종점 (예: 2번, 관설동)',
                            hintMaxLines: 2,
                            prefixIcon: const Icon(Icons.search_rounded),
                            suffixIcon: _search.text.isEmpty
                                ? null
                                : IconButton(
                                    tooltip: '검색 지우기',
                                    onPressed: () {
                                      _search.clear();
                                      _focus.requestFocus();
                                    },
                                    icon: const Icon(Icons.close_rounded),
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: FutureBuilder<_HomeData>(
                future: _future,
                builder: (context, snapshot) {
                  if (!snapshot.hasData &&
                      snapshot.connectionState == ConnectionState.waiting) {
                    return const Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(
                        child: CircularProgressIndicator(
                          semanticsLabel: '시간표 불러오는 중',
                        ),
                      ),
                    );
                  }
                  if (snapshot.hasError) {
                    return LoadState(
                      message: '시간표를 불러오지 못했어요. 다시 시도해 주세요.',
                      onRetry: _refresh,
                      icon: Icons.cloud_off_outlined,
                    );
                  }
                  final data = snapshot.data;
                  if (data == null) return const SizedBox.shrink();
                  return Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 760),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                        child: _searching
                            ? _results(context, data.directory)
                            : _overview(context, data),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    ),
  );

  /// 검색 중: 즐겨찾기와 부가 정보는 접고 결과만 바로 아래에.
  Widget _results(BuildContext context, ScheduleDirectory directory) {
    final routes = directory.findRoutes(_query);
    final stops = directory.findTerminals(_query);
    if (routes.isEmpty && stops.isEmpty) {
      return NoResults(directory: directory, query: _query);
    }
    final numberFirst = isRouteNumberQuery(normalizeQuery(_query));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          liveRegion: true,
          child: Text(
            '검색 결과 ${routes.length + stops.length}개',
            style: TextStyle(color: context.bus.muted),
          ),
        ),
        ...(numberFirst
            ? [
                ..._routeSection(directory, routes),
                ..._stopSection(directory, stops),
              ]
            : [
                ..._stopSection(directory, stops),
                ..._routeSection(directory, routes),
              ]),
      ],
    );
  }

  List<Widget> _routeSection(
    ScheduleDirectory directory,
    List<String> routes,
  ) => [
    if (routes.isNotEmpty) ...[
      _heading(context, '노선', count: routes.length),
      for (final route in routes) RouteTile(directory: directory, route: route),
    ],
  ];

  List<Widget> _stopSection(ScheduleDirectory directory, List<String> stops) =>
      [
        if (stops.isNotEmpty) ...[
          _heading(context, '종점', count: stops.length),
          for (final stop in stops) StopTile(directory: directory, stop: stop),
        ],
      ];

  Widget _overview(BuildContext context, _HomeData data) {
    final directory = data.directory;
    final now = DateTime.now();
    final muted = TextStyle(fontSize: 14, color: context.bus.muted);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListenableBuilder(
          listenable: Favorites.instance,
          builder: (context, _) {
            final saved = Favorites.instance.entries
                .where(
                  (f) => f.isRoute
                      ? directory.routes.containsKey(f.name)
                      : directory.terminals.containsKey(f.name),
                )
                .toList();
            if (saved.isEmpty) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: KoText(
                  '자주 타는 버스나 종점의 ☆를 누르면 여기서 바로 볼 수 있어요.',
                  style: muted,
                ),
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _heading(context, '즐겨찾기'),
                for (final favorite in saved)
                  FavoriteCard(
                    key: ValueKey(favorite.key),
                    favorite: favorite,
                    buses: data.buses,
                    directory: directory,
                    now: now,
                  ),
              ],
            );
          },
        ),
        _heading(
          context,
          '노선',
          onAll: () => Navigator.pushNamed(context, AppRoutes.buses),
        ),
        for (final route in directory.findRoutes('').take(5))
          RouteTile(directory: directory, route: route),
        _heading(
          context,
          '종점',
          onAll: () => Navigator.pushNamed(context, AppRoutes.stops),
        ),
        for (final stop in directory.popularTerminals(5))
          StopTile(directory: directory, stop: stop),
        const SizedBox(height: 8),
        ScheduleStatus(result: _repository.lastResult, onRefresh: _refresh),
        const SizedBox(height: 8),
        KoText(
          '원주시 ITS 시간표 기준 · 실시간 도착 정보가 아닙니다',
          textAlign: TextAlign.center,
          style: muted,
        ),
      ],
    );
  }

  Widget _heading(
    BuildContext context,
    String text, {
    int? count,
    VoidCallback? onAll,
  }) => Padding(
    padding: const EdgeInsets.only(top: 8, bottom: 4),
    child: Row(
      children: [
        Expanded(
          child: Text(
            count == null ? text : '$text · $count',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        if (onAll != null)
          TextButton(onPressed: onAll, child: const Text('전체 보기')),
      ],
    ),
  );
}
