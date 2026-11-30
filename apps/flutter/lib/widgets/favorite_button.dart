import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/favorites.dart';

class FavoriteButton extends StatelessWidget {
  const FavoriteButton({
    super.key,
    required this.kind,
    required this.name,
    this.stop,
  });
  final String kind, name;

  /// 노선일 때 지금 보고 있는 출발 종점(다음에 홈에서 바로 보여 주기 위해 저장).
  final String? stop;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Favorites.instance,
    builder: (context, _) {
      final saved = Favorites.instance.contains(kind, name);
      final label = kind == 'route' ? '$name번' : name;
      final primary = Theme.of(context).colorScheme.primary;
      return IconButton(
        tooltip: '$label 즐겨찾기 ${saved ? '해제' : '저장'}',
        isSelected: saved,
        icon: const Icon(Icons.star_border_rounded),
        selectedIcon: Icon(Icons.star_rounded, color: primary),
        onPressed: () async {
          final messenger = ScaffoldMessenger.of(context);
          HapticFeedback.selectionClick();
          final ok = await Favorites.instance.toggle(kind, name, stop: stop);
          if (!context.mounted) return;
          messenger.hideCurrentSnackBar();
          if (!ok) {
            messenger.showSnackBar(
              const SnackBar(
                duration: Duration(days: 1),
                showCloseIcon: true,
                content: Text('즐겨찾기를 저장하지 못했어요. 별을 눌러 다시 시도해 주세요.'),
              ),
            );
          } else if (Favorites.instance.contains(kind, name)) {
            messenger.showSnackBar(
              SnackBar(
                persist: false,
                duration: const Duration(seconds: 5),
                content: const Text('즐겨찾기에 추가했어요'),
                action: SnackBarAction(
                  label: '실행 취소',
                  onPressed: () =>
                      Favorites.instance.toggle(kind, name, stop: stop),
                ),
              ),
            );
          }
        },
      );
    },
  );
}
