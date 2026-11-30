import 'package:flutter/material.dart';
import '../../data/bus_repository.dart';
import '../../data/favorites.dart';
import '../../data/schedule_directory.dart';
import '../../theme/app_theme.dart';
import '../../widgets/directory_tiles.dart';
import '../../widgets/load_state.dart';
import '../../widgets/route_badge.dart';
import '../../widgets/schedule_status.dart';

/// Search and results scroll together so the keyboard and large text cannot hide them.
class DirectoryScreen extends StatefulWidget {
  const DirectoryScreen({super.key, required this.stops, this.repository});
  final bool stops;
  final BusRepository? repository;
  @override
  State<DirectoryScreen> createState() => _DirectoryScreenState();
}

class _DirectoryScreenState extends State<DirectoryScreen> {
  late final _repository = widget.repository ?? BusRepository.instance;
  final _search = TextEditingController();
  late Future<ScheduleDirectory> _future;
  @override
  void initState() {
    super.initState();
    Favorites.instance.load();
    _future = _load();
    _search.addListener(() => setState(() {}));
  }

  Future<ScheduleDirectory> _load() async =>
      ScheduleDirectory(await _repository.loadAllBusData());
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
      /* Retry below. */
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.stops ? '종점 찾기' : '노선 찾기')),
    body: SafeArea(
      child: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          children: [
            Semantics(
              label: widget.stops ? '출발 종점 검색' : '버스 번호 검색',
              child: cappedField(
                context,
                TextField(
                  controller: _search,
                  textInputAction: TextInputAction.search,
                  onTapOutside: (_) => FocusScope.of(context).unfocus(),
                  style: const TextStyle(fontSize: 18),
                  decoration: InputDecoration(
                    hintText: widget.stops
                        ? '종점 이름 (예: 관설동, 장양리)'
                        : '버스 번호 (예: 2번, 2-1, 100)',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _search.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: '검색 지우기',
                            onPressed: _search.clear,
                            icon: const Icon(Icons.close),
                          ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            FutureBuilder<ScheduleDirectory>(
              future: _future,
              builder: (context, snapshot) {
                if (!snapshot.hasData &&
                    snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(
                      semanticsLabel: '시간표 목록 불러오는 중',
                    ),
                  );
                }
                if (snapshot.hasError) {
                  return LoadState(
                    message: '시간표를 불러오지 못했어요. 인터넷 연결을 확인하고 다시 시도하세요.',
                    onRetry: _refresh,
                  );
                }
                final directory = snapshot.data;
                if (directory == null) return const SizedBox.shrink();
                final names = widget.stops
                    ? directory.findTerminals(_search.text)
                    : directory.findRoutes(_search.text);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        '검색 결과 ${names.length}개',
                        style: TextStyle(color: context.bus.muted),
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (names.isEmpty) ...[
                      NoResults(
                        directory: directory,
                        query: _search.text,
                        routes: !widget.stops,
                        stops: widget.stops,
                      ),
                      TextButton(
                        onPressed: _search.clear,
                        child: const Text('검색 초기화'),
                      ),
                    ],
                    for (final name in names)
                      widget.stops
                          ? StopTile(directory: directory, stop: name)
                          : RouteTile(directory: directory, route: name),
                    const SizedBox(height: 8),
                    ScheduleStatus(
                      result: _repository.lastResult,
                      onRefresh: _refresh,
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    ),
  );
}
