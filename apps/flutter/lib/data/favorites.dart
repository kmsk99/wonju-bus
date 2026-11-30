import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 즐겨찾기 한 항목. 노선은 마지막으로 본 출발 종점을 함께 기억한다.
@immutable
class Favorite {
  const Favorite(this.kind, this.name, [this.stop]);
  final String kind, name;
  final String? stop;
  bool get isRoute => kind == 'route';
  String get key => jsonEncode([kind, name]);
  String encode() => jsonEncode([kind, name, if (stop != null) stop]);

  static Favorite? decode(Object? value) {
    try {
      final list = value is String ? jsonDecode(value) : value;
      if (list is List &&
          (list.length == 2 || list.length == 3) &&
          (list[0] == 'route' || list[0] == 'stop') &&
          list[1] is String &&
          (list.length == 2 || list[2] == null || list[2] is String)) {
        return Favorite(
          list[0] as String,
          list[1] as String,
          list.length == 3 ? list[2] as String? : null,
        );
      }
    } catch (_) {
      /* 손상된 항목은 건너뜁니다. */
    }
    return null;
  }
}

/// Favorites stay on this device; no account or server storage.
///
/// 저장 형식: `favorites.v2` = ["[\"route\",\"2\",\"관설동종점\"]", ...].
/// 예전 `favorites.v1`(종류·이름만) 값은 처음 불러올 때 v2로 옮긴다.
class Favorites extends ChangeNotifier {
  static final instance = Favorites();
  static const _keyV1 = 'favorites.v1';
  static const _keyV2 = 'favorites.v2';
  final Map<String, Favorite> _items = {};
  bool _loaded = false;
  Future<void>? _pending;

  /// 저장한 순서대로.
  List<Favorite> get entries => _items.values.toList();
  bool contains(String kind, String name) =>
      _items.containsKey(Favorite(kind, name).key);
  String? lastStop(String route) => _items[Favorite('route', route).key]?.stop;

  Future<void> load() async {
    if (_loaded) return;
    if (_pending != null) return _pending;
    _pending = _load();
    try {
      await _pending;
    } finally {
      _pending = null;
    }
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final v2 = prefs.getStringList(_keyV2);
      final source = v2 ?? prefs.getStringList(_keyV1) ?? <String>[];
      for (final raw in source) {
        final item = Favorite.decode(raw);
        if (item != null) _items.putIfAbsent(item.key, () => item);
      }
      if (v2 == null && _items.isNotEmpty) {
        // v1 값은 지우지 않고 남겨 두어 이전 버전으로 돌아가도 즐겨찾기가 보인다.
        await prefs.setStringList(
          _keyV2,
          _items.values.map((e) => e.encode()).toList(),
        );
      }
      _loaded = true;
      notifyListeners();
    } catch (_) {
      /* Saving can be retried when device storage is available. */
    }
  }

  Future<bool> _save(Map<String, Favorite> next) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final values = next.values.map((e) => e.encode()).toList();
      if (!await prefs.setStringList(_keyV2, values)) return false;
      // 이전 버전과의 호환을 위해 v1도 함께 맞춘다.
      await prefs.setStringList(_keyV1, next.values.map((e) => e.key).toList());
      _items
        ..clear()
        ..addAll(next);
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool>? _saving;
  Future<T> _serial<T>(Future<T> Function() task) {
    final previous = _saving;
    final work = () async {
      if (previous != null) await previous;
      return task();
    }();
    _saving = work.then((_) => true, onError: (_) => false);
    return work;
  }

  /// 즐겨찾기를 켜거나 끈다. 노선을 켤 때 [stop]이 있으면 함께 저장한다.
  Future<bool> toggle(String kind, String name, {String? stop}) =>
      _serial(() async {
        await load();
        final next = {..._items};
        final item = Favorite(kind, name, kind == 'route' ? stop : null);
        if (next.remove(item.key) == null) next[item.key] = item;
        return _save(next);
      });

  /// 즐겨찾기한 노선이면 마지막으로 본 출발 종점을 갱신한다.
  Future<bool> rememberStop(String route, String stop) => _serial(() async {
    await load();
    final key = Favorite('route', route).key;
    final current = _items[key];
    if (current == null || current.stop == stop) return true;
    return _save({..._items, key: Favorite('route', route, stop)});
  });
}
