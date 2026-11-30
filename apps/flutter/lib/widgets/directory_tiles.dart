import 'ko_text.dart';
import 'package:flutter/material.dart';
import '../app_routes.dart';
import '../data/favorites.dart';
import '../data/schedule_directory.dart';
import '../theme/app_theme.dart';
import 'favorite_button.dart';
import 'route_badge.dart';

void openRoute(BuildContext context, String route, {String? stop}) =>
    Navigator.pushNamed(
      context,
      AppRoutes.busDetail,
      arguments: stop == null ? route : (route, stop),
    );

void openStop(BuildContext context, String stop) =>
    Navigator.pushNamed(context, AppRoutes.stopDetail, arguments: stop);

/// 검색·목록에서 노선 한 줄: 번호 배지 + 기점·종점 + 즐겨찾기.
class RouteTile extends StatelessWidget {
  const RouteTile({super.key, required this.directory, required this.route});
  final ScheduleDirectory directory;
  final String route;
  @override
  Widget build(BuildContext context) {
    final ends = routeEndsLabel(directory.routes[route]);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => openRoute(
            context,
            route,
            stop: Favorites.instance.lastStop(route),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 72),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
              child: Row(
                children: [
                  ExcludeSemantics(child: RouteBadge(route)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$route번',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        if (ends.isNotEmpty)
                          KoText(
                            ends,
                            style: TextStyle(
                              fontSize: 14,
                              color: context.bus.muted,
                            ),
                          ),
                      ],
                    ),
                  ),
                  FavoriteButton(kind: 'route', name: route),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 검색·목록에서 종점 한 줄.
class StopTile extends StatelessWidget {
  const StopTile({super.key, required this.directory, required this.stop});
  final ScheduleDirectory directory;
  final String stop;
  @override
  Widget build(BuildContext context) {
    final count = directory.terminals[stop]?.length ?? 0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => openStop(context, stop),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 72),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 4, 8),
              child: Row(
                children: [
                  Icon(
                    Icons.place_outlined,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        KoText(
                          stop,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(
                          '연결 노선 $count개',
                          style: TextStyle(
                            fontSize: 14,
                            color: context.bus.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  FavoriteButton(kind: 'stop', name: stop),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 결과가 없을 때: 가까운 후보와 자주 찾는 종점을 링크로 제시한다.
class NoResults extends StatelessWidget {
  const NoResults({
    super.key,
    required this.directory,
    required this.query,
    this.routes = true,
    this.stops = true,
  });
  final ScheduleDirectory directory;
  final String query;
  final bool routes, stops;
  @override
  Widget build(BuildContext context) {
    final near = directory.suggestions(query, limit: 5);
    final nearRoutes = routes ? near.routes : <String>[];
    final nearStops = stops ? near.stops : <String>[];
    final nearCount = nearRoutes.length + nearStops.length;
    final popular = directory.popularTerminals(5);
    Widget chips(String title, List<Widget> children) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 16, bottom: 8),
          child: Text(title, style: Theme.of(context).textTheme.titleMedium),
        ),
        Wrap(spacing: 8, runSpacing: 4, children: children),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Semantics(
            liveRegion: true,
            child: KoText(
              '“${query.trim()}”에 일치하는 ${routes && stops
                  ? '노선이나 종점이'
                  : routes
                  ? '노선이'
                  : '종점이'} 없어요.\n번호나 이름을 다시 확인해 주세요.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
        if (nearCount > 0)
          chips('혹시 이거였나요?', [
            for (final route in nearRoutes)
              ActionChip(
                avatar: const Icon(Icons.directions_bus_outlined, size: 18),
                label: Text('$route번'),
                onPressed: () => openRoute(context, route),
              ),
            for (final stop in nearStops)
              ActionChip(
                avatar: const Icon(Icons.place_outlined, size: 18),
                label: Text(stop),
                onPressed: () => openStop(context, stop),
              ),
          ]),
        if (stops && popular.isNotEmpty)
          chips('자주 찾는 종점', [
            for (final stop in popular)
              ActionChip(
                avatar: const Icon(Icons.place_outlined, size: 18),
                label: Text(stop),
                onPressed: () => openStop(context, stop),
              ),
          ]),
      ],
    );
  }
}
