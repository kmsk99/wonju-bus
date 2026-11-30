import 'ko_text.dart';
import 'package:flutter/material.dart';
import '../data/favorites.dart';
import '../data/schedule_directory.dart';
import '../models/bus_models.dart';
import '../theme/app_theme.dart';
import '../utils/favorite_departures.dart';
import '../utils/time_format.dart';
import 'directory_tiles.dart';
import 'favorite_button.dart';
import 'route_badge.dart';

/// 홈의 즐겨찾기 카드: 노선은 "OO 출발 11:36 · 26분 후", 종점은 가장 빠른 출발 몇 개.
class FavoriteCard extends StatelessWidget {
  const FavoriteCard({
    super.key,
    required this.favorite,
    required this.buses,
    required this.directory,
    required this.now,
  });
  final Favorite favorite;
  final List<BusData> buses;
  final ScheduleDirectory directory;
  final DateTime now;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Card(
      child: favorite.isRoute
          ? _RouteFavorite(
              favorite: favorite,
              buses: buses,
              directory: directory,
              now: now,
            )
          : _StopFavorite(
              favorite: favorite,
              buses: buses,
              directory: directory,
              now: now,
            ),
    ),
  );
}

class _RouteFavorite extends StatelessWidget {
  const _RouteFavorite({
    required this.favorite,
    required this.buses,
    required this.directory,
    required this.now,
  });
  final Favorite favorite;
  final List<BusData> buses;
  final ScheduleDirectory directory;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final colors = context.bus;
    final route = favorite.name;
    final data = routeFavoriteDepartures(
      buses,
      directory,
      route,
      favorite.stop,
      now,
    );
    final next = data.departures.isEmpty ? null : data.departures.first;
    final later = data.departures.skip(1).toList();
    final stop = data.stop;
    final relative = next == null ? null : relativeDeparture(next.at, now);
    final semantics = [
      '$route번',
      if (stop != null) '$stop 출발',
      if (next != null) '${spokenTime(next.time)}, $relative' else '남은 출발이 없어요',
    ].join(', ');
    return Row(
      children: [
        Expanded(
          child: Semantics(
            button: true,
            label: semantics,
            excludeSemantics: true,
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => openRoute(context, route, stop: stop),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 0, 12),
                child: badgeAndBody(
                  context,
                  RouteBadge(route, large: true),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (stop != null)
                        KoText(
                          '$stop 출발',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: colors.ink,
                          ),
                        ),
                      if (next == null)
                        Text(
                          '남은 출발이 없어요',
                          style: TextStyle(fontSize: 16, color: colors.muted),
                        )
                      else ...[
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 10,
                          children: [
                            Text(
                              next.time,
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
                            Text(
                              relative!,
                              softWrap: false,
                              textScaler: capped(context),
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                          ],
                        ),
                        if (later.isNotEmpty)
                          Text(
                            '이어서 ${later.map((d) => d.time).join(' · ')}',
                            style: TextStyle(
                              fontSize: 14,
                              color: colors.muted,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        FavoriteButton(kind: 'route', name: route),
      ],
    );
  }
}

class _StopFavorite extends StatelessWidget {
  const _StopFavorite({
    required this.favorite,
    required this.buses,
    required this.directory,
    required this.now,
  });
  final Favorite favorite;
  final List<BusData> buses;
  final ScheduleDirectory directory;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final colors = context.bus;
    final stop = favorite.name;
    final departures = stopFavoriteDepartures(buses, directory, stop, now);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => openStop(context, stop),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 0, 14),
                  child: Row(
                    children: [
                      Icon(
                        Icons.place_outlined,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: KoText(
                          '$stop 출발',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            FavoriteButton(kind: 'stop', name: stop),
          ],
        ),
        if (departures.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Text(
              '남은 출발이 없어요',
              style: TextStyle(fontSize: 16, color: colors.muted),
            ),
          ),
        for (final d in departures)
          Semantics(
            button: true,
            excludeSemantics: true,
            label:
                '${d.route}번, ${departureSemantics(time: d.time, stop: d.stop, relative: relativeDeparture(d.at, now))}',
            child: InkWell(
              onTap: () => openRoute(context, d.route, stop: stop),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 56),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
                  child: Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    runSpacing: 4,
                    children: [
                      RouteBadge(d.route),
                      Text(
                        d.time,
                        softWrap: false,
                        textScaler: capped(context),
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: colors.ink,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      Text(
                        relativeDeparture(d.at, now),
                        softWrap: false,
                        textScaler: capped(context),
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        const SizedBox(height: 8),
      ],
    );
  }
}
