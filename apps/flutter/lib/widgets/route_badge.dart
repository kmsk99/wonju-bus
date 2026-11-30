import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// 노선 번호 배지. 목록에서 가장 눈에 띄는 요소.
class RouteBadge extends StatelessWidget {
  const RouteBadge(this.route, {super.key, this.large = false});
  final String route;
  final bool large;
  @override
  Widget build(BuildContext context) {
    final colors = context.bus;
    final scale = MediaQuery.textScalerOf(context);
    return Container(
      constraints: BoxConstraints(
        minWidth: large ? 68 : 60,
        minHeight: large ? 48 : 40,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: colors.badge,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: Text(
          route,
          maxLines: 1,
          softWrap: false,
          textScaler: scale.clamp(maxScaleFactor: 1.6),
          style: TextStyle(
            color: colors.onBadge,
            fontSize: large ? 22 : 18,
            fontWeight: FontWeight.w800,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }
}

/// 글자가 아주 커지면 배지를 위에 쌓아 본문 폭을 확보한다.
Widget badgeAndBody(BuildContext context, Widget badge, Widget body) {
  if (MediaQuery.textScalerOf(context).scale(16) > 24) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Align(alignment: Alignment.centerLeft, child: badge),
        const SizedBox(height: 8),
        body,
      ],
    );
  }
  return Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      badge,
      const SizedBox(width: 12),
      Expanded(child: body),
    ],
  );
}

/// 검색창은 글자가 너무 커져 입력란이 화면을 가리지 않도록 한도를 둔다.
Widget cappedField(BuildContext context, Widget field) => MediaQuery(
  data: MediaQuery.of(context).copyWith(textScaler: capped(context, 1.8)),
  child: field,
);
